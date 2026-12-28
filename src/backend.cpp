#include "backend.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocale>
#include <QSaveFile>
#include <QStandardPaths>
#include <QTextDocument>
#include <QTextDocumentFragment>
#include <QUrl>
#include <QUuid>

namespace {

QString defaultDir() {
    const QString d = QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation);
    return d.isEmpty() ? QDir::homePath() + "/.local/share/scratch" : d;
}

QString plainToHtml(const QString &plain) {
    QString body;
    for (const QString &line : plain.split('\n'))
        body += "<p>" + line.toHtmlEscaped() + "</p>";
    return body;
}

QString freshId() {
    return QUuid::createUuid().toString(QUuid::WithoutBraces);
}

} // namespace

Backend::Backend(const QString &storageDir, QObject *parent) : QObject(parent) {
    m_dir = storageDir.isEmpty() ? defaultDir() : storageDir;
    QDir().mkpath(m_dir);
    m_padsDir = m_dir + "/pads";
    QDir().mkpath(m_padsDir);
    m_manifestPath = m_dir + "/pads.json";

    m_settings = new QSettings(m_dir + "/settings.ini", QSettings::IniFormat, this);
    m_fontFamily = m_settings->value("fontFamily", QStringLiteral("sans-serif")).toString();
    m_fontSize = qBound(8, m_settings->value("fontSize", 16).toInt(), 48);
    m_inverted = m_settings->value("inverted", false).toBool();

    m_saveTimer.setSingleShot(true);
    m_saveTimer.setInterval(300);
    connect(&m_saveTimer, &QTimer::timeout, this, &Backend::saveCurrentHtml);

    load();
}

Backend::~Backend() { flush(); }

QString Backend::padPath(const QString &id) const {
    return m_padsDir + "/" + id + ".html";
}

QStringList Backend::padNames() const {
    QStringList names;
    names.reserve(m_pads.size());
    for (const Pad &p : m_pads)
        names.append(p.name);
    return names;
}

QVariantList Backend::padPinned() const {
    QVariantList out;
    out.reserve(m_pads.size());
    for (const Pad &p : m_pads)
        out.append(p.pinned);
    return out;
}

QString Backend::currentName() const {
    return (m_currentIndex >= 0 && m_currentIndex < m_pads.size()) ? m_pads[m_currentIndex].name : QString();
}

QString Backend::html() const {
    return (m_currentIndex >= 0 && m_currentIndex < m_pads.size()) ? m_pads[m_currentIndex].html : QString();
}

void Backend::setHtml(const QString &html) {
    if (m_currentIndex < 0 || m_currentIndex >= m_pads.size())
        return;
    if (m_pads[m_currentIndex].html == html)
        return;
    m_pads[m_currentIndex].html = html;
    emit htmlChanged();
    m_saveTimer.start();
}

void Backend::setCurrentIndex(int index) {
    if (index < 0 || index >= m_pads.size() || index == m_currentIndex)
        return;
    // Any pending save belongs to the old pad; flush before switching so the
    // in-memory current reflects what is on disk.
    flush();
    m_currentIndex = index;
    emit currentIndexChanged();
    emit htmlChanged();
    emit fontFamilyChanged();
    emit fontSizeChanged();
    saveManifest();
}

void Backend::newPad() {
    Pad p;
    p.id = freshId();
    // Find the next free "Pad N".
    int n = m_pads.size() + 1;
    QStringList existing = padNames();
    while (existing.contains(tr("Pad %1").arg(n)))
        ++n;
    p.name = tr("Pad %1").arg(n);
    m_pads.append(p);
    // Write an empty file so the pad exists on disk even before typing.
    QSaveFile pf(padPath(p.id));
    pf.setDirectWriteFallback(false);
    if (pf.open(QIODevice::WriteOnly))
        pf.commit();
    emit padsChanged();
    setCurrentIndex(m_pads.size() - 1);
    // setCurrentIndex no-ops when the index is already current (only one pad);
    // force an html signal so the window syncs.
    if (m_pads.size() == 1) {
        emit currentIndexChanged();
        emit htmlChanged();
    }
    saveManifest();
}

void Backend::renamePad(int index, const QString &name) {
    if (index < 0 || index >= m_pads.size())
        return;
    const QString trimmed = name.trimmed();
    if (trimmed.isEmpty() || m_pads[index].name == trimmed)
        return;
    m_pads[index].name = trimmed;
    emit padsChanged();
    if (index == m_currentIndex)
        emit currentIndexChanged();
    saveManifest();
}

void Backend::deletePad(int index) {
    if (index < 0 || index >= m_pads.size() || m_pads.size() == 1)
        return;
    flush();
    QFile::remove(padPath(m_pads[index].id));
    m_pads.remove(index);
    // The current index shifts when we delete one before it, or past the end.
    int newIndex = m_currentIndex;
    if (index < m_currentIndex)
        --newIndex;
    if (newIndex >= m_pads.size())
        newIndex = m_pads.size() - 1;
    m_currentIndex = newIndex;
    emit padsChanged();
    emit currentIndexChanged();
    emit htmlChanged();
    saveManifest();
}

void Backend::togglePin(int index) {
    if (index < 0 || index >= m_pads.size())
        return;
    const QString activeId = (m_currentIndex >= 0 && m_currentIndex < m_pads.size())
                                 ? m_pads[m_currentIndex].id
                                 : QString();
    Pad p = m_pads.takeAt(index);
    p.pinned = !p.pinned;
    // Pinned pads cluster at the top of the list; unpinning drops the pad to
    // the top of the unpinned group, just below the last pinned one.
    int insertAt = 0;
    for (int i = 0; i < m_pads.size(); ++i) {
        if (p.pinned ? !m_pads[i].pinned : m_pads[i].pinned)
            continue;
        if (p.pinned)
            insertAt = i;
        else
            insertAt = i + 1;
        if (p.pinned)
            break;
    }
    if (p.pinned && insertAt == 0 && !m_pads.isEmpty() && m_pads.first().pinned) {
        // All existing pads are pinned; append after them.
        insertAt = m_pads.size();
    }
    m_pads.insert(insertAt, p);

    // Restore the active pad by id so toggling pin never jumps you off the
    // pad you were on.
    if (!activeId.isEmpty()) {
        for (int i = 0; i < m_pads.size(); ++i) {
            if (m_pads[i].id == activeId) {
                m_currentIndex = i;
                break;
            }
        }
    }
    emit padsChanged();
    emit currentIndexChanged();
    saveManifest();
}

void Backend::movePad(int from, int to) {
    if (from < 0 || from >= m_pads.size() || to < 0 || to >= m_pads.size() || from == to)
        return;
    // Drag-reorder stays within the pinned / unpinned group it started in; a
    // drag across the boundary snaps to the nearest valid slot. This keeps
    // pinned pads at the top without blocking drag inside a group.
    const bool movingPinned = m_pads[from].pinned;
    while (to > 0 && m_pads[to - (to > from ? 0 : 1)].pinned != movingPinned && to != from)
        to += (to > from) ? -1 : 1;
    if (from == to)
        return;
    const QString activeId = (m_currentIndex >= 0 && m_currentIndex < m_pads.size())
                                 ? m_pads[m_currentIndex].id
                                 : QString();
    Pad p = m_pads.takeAt(from);
    if (to > from) --to;
    m_pads.insert(to, p);
    if (!activeId.isEmpty()) {
        for (int i = 0; i < m_pads.size(); ++i) {
            if (m_pads[i].id == activeId) {
                m_currentIndex = i;
                break;
            }
        }
    }
    emit padsChanged();
    emit currentIndexChanged();
    saveManifest();
}

QVariantList Backend::searchPads(const QString &needle) const {
    QVariantList out;
    if (needle.trimmed().isEmpty())
        return out;
    const QString n = needle.trimmed();
    for (int i = 0; i < m_pads.size(); ++i) {
        const Pad &p = m_pads[i];
        // Plain-text view of the pad (stripping HTML tags) for matching and
        // for a readable snippet.
        QTextDocument doc;
        doc.setHtml(p.html);
        const QString plain = doc.toPlainText();
        const int idx = plain.indexOf(n, 0, Qt::CaseInsensitive);
        if (idx < 0 && !p.name.contains(n, Qt::CaseInsensitive))
            continue;
        QString snippet;
        if (idx >= 0) {
            const int start = qMax(0, idx - 20);
            const int end = qMin(plain.size(), idx + n.size() + 40);
            snippet = (start > 0 ? QStringLiteral("…") : QString()) +
                      plain.mid(start, end - start) +
                      (end < plain.size() ? QStringLiteral("…") : QString());
            snippet = snippet.simplified();
        }
        QVariantMap hit;
        hit["index"] = i;
        hit["name"] = p.name;
        hit["pinned"] = p.pinned;
        hit["snippet"] = snippet;
        out.append(hit);
    }
    return out;
}

QString Backend::exportMarkdown() const {
    if (m_currentIndex < 0 || m_currentIndex >= m_pads.size())
        return QString();
    QTextDocument doc;
    doc.setHtml(m_pads[m_currentIndex].html);
    // Qt 6's built-in MarkdownDialect is GitHub-flavored: tables, task lists,
    // fenced code blocks, strikethrough.
    return QStringLiteral("# ") + m_pads[m_currentIndex].name +
           QStringLiteral("\n\n") +
           doc.toMarkdown(QTextDocument::MarkdownDialectGitHub);
}

bool Backend::writeMarkdownTo(const QString &path) const {
    QString actual = path;
    if (actual.startsWith("file://"))
        actual = QUrl(actual).toLocalFile();
    QFile out(actual);
    if (!out.open(QIODevice::WriteOnly | QIODevice::Truncate))
        return false;
    out.write(exportMarkdown().toUtf8());
    return true;
}

void Backend::nextPad() {
    if (m_pads.size() < 2)
        return;
    setCurrentIndex((m_currentIndex + 1) % m_pads.size());
}

void Backend::prevPad() {
    if (m_pads.size() < 2)
        return;
    setCurrentIndex((m_currentIndex - 1 + m_pads.size()) % m_pads.size());
}

QString Backend::fontFamily() const {
    if (m_currentIndex >= 0 && m_currentIndex < m_pads.size()) {
        const QString pf = m_pads[m_currentIndex].fontFamily;
        if (!pf.isEmpty())
            return pf;
    }
    return m_fontFamily;
}

void Backend::setFontFamily(const QString &family) {
    // Per-pad override; global default stays as the fallback for new pads.
    if (m_currentIndex >= 0 && m_currentIndex < m_pads.size()) {
        if (m_pads[m_currentIndex].fontFamily == family)
            return;
        m_pads[m_currentIndex].fontFamily = family;
        saveManifest();
        emit fontFamilyChanged();
        return;
    }
    if (m_fontFamily == family)
        return;
    m_fontFamily = family;
    m_settings->setValue("fontFamily", family);
    m_settings->sync();
    emit fontFamilyChanged();
}

void Backend::cycleFontFamily() {
    static const QStringList families{
        QStringLiteral("sans-serif"),
        QStringLiteral("serif"),
        QStringLiteral("monospace"),
    };
    const int i = families.indexOf(fontFamily());
    setFontFamily(families.value((i + 1) % families.size()));
}

int Backend::fontSize() const {
    if (m_currentIndex >= 0 && m_currentIndex < m_pads.size()) {
        const int ps = m_pads[m_currentIndex].fontSize;
        if (ps > 0)
            return ps;
    }
    return m_fontSize;
}

void Backend::setFontSize(int size) {
    size = qBound(8, size, 48);
    if (m_currentIndex >= 0 && m_currentIndex < m_pads.size()) {
        if (m_pads[m_currentIndex].fontSize == size)
            return;
        m_pads[m_currentIndex].fontSize = size;
        saveManifest();
        emit fontSizeChanged();
        return;
    }
    if (m_fontSize == size)
        return;
    m_fontSize = size;
    m_settings->setValue("fontSize", size);
    m_settings->sync();
    emit fontSizeChanged();
}

void Backend::bumpFontSize(int delta) { setFontSize(fontSize() + delta); }
void Backend::resetFontSize() {
    // Reset clears the pad-level override and falls back to the global default.
    if (m_currentIndex >= 0 && m_currentIndex < m_pads.size()) {
        if (m_pads[m_currentIndex].fontSize != 0 || !m_pads[m_currentIndex].fontFamily.isEmpty()) {
            m_pads[m_currentIndex].fontSize = 0;
            m_pads[m_currentIndex].fontFamily.clear();
            saveManifest();
            emit fontSizeChanged();
            emit fontFamilyChanged();
            return;
        }
    }
    setFontSize(16);
}

void Backend::setInverted(bool inverted) {
    if (m_inverted == inverted)
        return;
    m_inverted = inverted;
    m_settings->setValue("inverted", inverted);
    m_settings->sync();
    emit invertedChanged();
}

void Backend::toggleInverted() { setInverted(!m_inverted); }

void Backend::clear() {
    setHtml(QString());
    flush();
}

QString Backend::timestamp() const {
    return QLocale().toString(QDateTime::currentDateTime(), QLocale::ShortFormat);
}

void Backend::flush() {
    if (m_saveTimer.isActive()) {
        m_saveTimer.stop();
        saveCurrentHtml();
    }
}

void Backend::load() {
    QFile file(m_manifestPath);
    QString activeId;
    if (file.open(QIODevice::ReadOnly)) {
        const QJsonObject root = QJsonDocument::fromJson(file.readAll()).object();
        activeId = root.value("activeId").toString();
        for (const QJsonValue &v : root.value("pads").toArray()) {
            const QJsonObject o = v.toObject();
            Pad p;
            p.id = o.value("id").toString();
            p.name = o.value("name").toString();
            p.pinned = o.value("pinned").toBool(false);
            p.fontFamily = o.value("fontFamily").toString();
            p.fontSize = o.value("fontSize").toInt(0);
            if (p.id.isEmpty() || p.name.isEmpty())
                continue;
            QFile pf(padPath(p.id));
            if (pf.open(QIODevice::ReadOnly))
                p.html = QString::fromUtf8(pf.readAll());
            m_pads.append(p);
        }
    }

    migrateLegacyIfNeeded();

    if (m_pads.isEmpty()) {
        Pad p;
        p.id = freshId();
        p.name = tr("Scratch");
        m_pads.append(p);
        saveManifest();
    }

    m_currentIndex = 0;
    if (!activeId.isEmpty()) {
        for (int i = 0; i < m_pads.size(); ++i) {
            if (m_pads[i].id == activeId) {
                m_currentIndex = i;
                break;
            }
        }
    }
}

void Backend::migrateLegacyIfNeeded() {
    // Old versions saved one pad to scratchpad.html. If the manifest did not
    // name any pads, read that file as the user's first pad and keep the old
    // one as a .bak so nothing can get lost.
    if (!m_pads.isEmpty())
        return;
    const QString legacyHtmlPath = m_dir + "/scratchpad.html";
    const QString legacyTxtPath = m_dir + "/scratchpad.txt";
    QFile html(legacyHtmlPath);
    QFile txt(legacyTxtPath);
    Pad p;
    p.id = freshId();
    p.name = tr("Scratch");

    if (html.open(QIODevice::ReadOnly)) {
        p.html = QString::fromUtf8(html.readAll());
        html.close();
    } else if (txt.open(QIODevice::ReadOnly)) {
        p.html = plainToHtml(QString::fromUtf8(txt.readAll()));
        txt.close();
    } else {
        return;
    }

    QSaveFile pf(padPath(p.id));
    pf.setDirectWriteFallback(false);
    if (!pf.open(QIODevice::WriteOnly))
        return;
    pf.write(p.html.toUtf8());
    pf.commit();
    m_pads.append(p);

    if (QFile::exists(legacyHtmlPath))
        QFile::rename(legacyHtmlPath, legacyHtmlPath + ".bak");
    if (QFile::exists(legacyTxtPath) && !QFile::exists(legacyHtmlPath))
        QFile::rename(legacyTxtPath, legacyTxtPath + ".bak");

    saveManifest();
}

void Backend::saveCurrentHtml() {
    if (m_currentIndex < 0 || m_currentIndex >= m_pads.size())
        return;
    const Pad &p = m_pads[m_currentIndex];
    QSaveFile file(padPath(p.id));
    file.setDirectWriteFallback(false);
    if (!file.open(QIODevice::WriteOnly))
        return;
    file.write(p.html.toUtf8());
    file.commit();
}

void Backend::saveManifest() {
    QJsonArray arr;
    for (const Pad &p : m_pads) {
        QJsonObject o;
        o["id"] = p.id;
        o["name"] = p.name;
        if (p.pinned)
            o["pinned"] = true;
        if (!p.fontFamily.isEmpty())
            o["fontFamily"] = p.fontFamily;
        if (p.fontSize > 0)
            o["fontSize"] = p.fontSize;
        arr.append(o);
    }
    QJsonObject root;
    root["pads"] = arr;
    if (m_currentIndex >= 0 && m_currentIndex < m_pads.size())
        root["activeId"] = m_pads[m_currentIndex].id;

    QSaveFile file(m_manifestPath);
    file.setDirectWriteFallback(false);
    if (!file.open(QIODevice::WriteOnly))
        return;
    file.write(QJsonDocument(root).toJson(QJsonDocument::Indented));
    file.commit();
}
