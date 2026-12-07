#include "backend.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QLocale>
#include <QSaveFile>
#include <QStandardPaths>
#include <QStringList>

namespace {

QString defaultDir() {
    const QString d = QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation);
    return d.isEmpty() ? QDir::homePath() + "/.local/share/scratch" : d;
}

// What an older version of Scratch wrote: plain text, one line per line.
// Wrap each line as an escaped paragraph so nothing is lost or re-interpreted.
QString plainToHtml(const QString &plain) {
    QString body;
    for (const QString &line : plain.split('\n'))
        body += "<p>" + line.toHtmlEscaped() + "</p>";
    return body;
}

} // namespace

Backend::Backend(const QString &storageDir, QObject *parent) : QObject(parent) {
    m_dir = storageDir.isEmpty() ? defaultDir() : storageDir;
    QDir().mkpath(m_dir);
    m_path = m_dir + "/scratchpad.html";
    m_oldPath = m_dir + "/scratchpad.txt";

    // A tiny INI file beside the pad for the font prefs. Keeping it per
    // storage directory means the tests get their own settings for free.
    m_settings = new QSettings(m_dir + "/settings.ini", QSettings::IniFormat, this);
    m_fontFamily = m_settings->value("fontFamily", QStringLiteral("sans-serif")).toString();
    m_fontSize = qBound(8, m_settings->value("fontSize", 16).toInt(), 48);
    m_inverted = m_settings->value("inverted", false).toBool();

    m_saveTimer.setSingleShot(true);
    m_saveTimer.setInterval(300);
    connect(&m_saveTimer, &QTimer::timeout, this, &Backend::save);

    load();
}

Backend::~Backend() { flush(); }

void Backend::setHtml(const QString &html) {
    if (m_html == html)
        return;
    m_html = html;
    emit htmlChanged();
    m_saveTimer.start();
}

void Backend::setFontFamily(const QString &family) {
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
    const int i = families.indexOf(m_fontFamily);
    setFontFamily(families.value((i + 1) % families.size()));
}

void Backend::setFontSize(int size) {
    size = qBound(8, size, 48);
    if (m_fontSize == size)
        return;
    m_fontSize = size;
    m_settings->setValue("fontSize", size);
    m_settings->sync();
    emit fontSizeChanged();
}

void Backend::bumpFontSize(int delta) { setFontSize(m_fontSize + delta); }
void Backend::resetFontSize() { setFontSize(16); }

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
    // Through QLocale so the picked language sets the format: Danish gets
    // Danish months and 24-hour time, English gets its own.
    return QLocale().toString(QDateTime::currentDateTime(), QLocale::ShortFormat);
}

void Backend::flush() {
    if (m_saveTimer.isActive()) {
        m_saveTimer.stop();
        save();
    }
}

void Backend::load() {
    QFile file(m_path);
    if (file.open(QIODevice::ReadOnly)) {
        m_html = QString::fromUtf8(file.readAll());
        emit htmlChanged();
        return;
    }
    // Pads written by the plain-text version keep working: read, wrap, save.
    QFile old(m_oldPath);
    if (old.open(QIODevice::ReadOnly)) {
        m_html = plainToHtml(QString::fromUtf8(old.readAll()));
        emit htmlChanged();
        save();
    }
}

void Backend::save() {
    QSaveFile file(m_path);
    file.setDirectWriteFallback(false);
    if (!file.open(QIODevice::WriteOnly))
        return;
    file.write(m_html.toUtf8());
    file.commit();
}
