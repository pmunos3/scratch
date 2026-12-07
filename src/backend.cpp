#include "backend.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QLocale>
#include <QSaveFile>
#include <QStandardPaths>

namespace {

QString defaultStorageDir() {
    // One persistent pad per user. AppLocalDataLocation picks the right
    // folder on this desktop (~/.local/share/scratch on Omarchy), with a
    // home-relative fallback for the rare case it returns nothing.
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation);
    return dir.isEmpty() ? QDir::homePath() + "/.local/share/scratch" : dir;
}

} // namespace

Backend::Backend(const QString &storageDir, QObject *parent) : QObject(parent) {
    const QString dir = storageDir.isEmpty() ? defaultStorageDir() : storageDir;
    QDir().mkpath(dir);
    m_path = dir + "/scratchpad.txt";

    // A rush of keys turns into one atomic save, not dozens, by waiting out
    // the typing before writing.
    m_saveTimer.setSingleShot(true);
    m_saveTimer.setInterval(300);
    connect(&m_saveTimer, &QTimer::timeout, this, &Backend::save);

    load();
}

Backend::~Backend() { flush(); }

void Backend::setText(const QString &text) {
    if (m_text == text)
        return;
    m_text = text;
    emit textChanged();
    m_saveTimer.start();
}

void Backend::clear() {
    setText(QString());
    flush();
}

QString Backend::timestamp() const {
    // Through QLocale so the Omarchy language picks the format: Danish gets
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
        m_text = QString::fromUtf8(file.readAll());
        emit textChanged();
    }
}

void Backend::save() {
    // setDirectWriteFallback(false) means a folder we can't write a temp file
    // in fails the save rather than truncating the pad in place.
    QSaveFile file(m_path);
    file.setDirectWriteFallback(false);
    if (!file.open(QIODevice::WriteOnly))
        return;
    file.write(m_text.toUtf8());
    file.commit();
}
