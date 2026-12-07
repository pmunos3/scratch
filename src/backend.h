#pragma once

#include <QObject>
#include <QString>
#include <QTimer>

// A scratchpad holds one text, autosaved. Everything the window shows is
// bound to `text`; a change from either side turns into one atomic write.
class Backend : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString text READ text WRITE setText NOTIFY textChanged)

public:
    // The directory defaults to AppLocalDataLocation; tests pass a temp one
    // so a run never touches the user's real pad.
    explicit Backend(const QString &storageDir = {}, QObject *parent = nullptr);
    ~Backend() override;

    QString text() const { return m_text; }
    void setText(const QString &text);

    Q_INVOKABLE void clear();
    Q_INVOKABLE QString timestamp() const;
    // Writes anything pending right now, instead of waiting for the debounce.
    Q_INVOKABLE void flush();

    QString filePath() const { return m_path; }

signals:
    void textChanged();

private:
    void load();
    void save();

    QString m_path;
    QString m_text;
    QTimer m_saveTimer;
};
