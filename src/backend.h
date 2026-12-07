#pragma once

#include <QObject>
#include <QSettings>
#include <QString>
#include <QTimer>

// The scratchpad's state: rich-text HTML, plus the font family and size the
// user last picked. The document is autosaved; the font prefs persist to a
// small QSettings file beside it.
class Backend : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString html READ html NOTIFY htmlChanged)
    Q_PROPERTY(QString fontFamily READ fontFamily WRITE setFontFamily NOTIFY fontFamilyChanged)
    Q_PROPERTY(int fontSize READ fontSize WRITE setFontSize NOTIFY fontSizeChanged)
    Q_PROPERTY(bool inverted READ inverted WRITE setInverted NOTIFY invertedChanged)

public:
    explicit Backend(const QString &storageDir = {}, QObject *parent = nullptr);
    ~Backend() override;

    QString html() const { return m_html; }
    // setHtml is Q_INVOKABLE rather than a WRITE on the property: QML pushes
    // changes imperatively from the TextArea, so a value binding would fight
    // the one-way sync.
    Q_INVOKABLE void setHtml(const QString &html);

    QString fontFamily() const { return m_fontFamily; }
    void setFontFamily(const QString &family);
    Q_INVOKABLE void cycleFontFamily();

    int fontSize() const { return m_fontSize; }
    void setFontSize(int size);
    Q_INVOKABLE void bumpFontSize(int delta);
    Q_INVOKABLE void resetFontSize();

    bool inverted() const { return m_inverted; }
    void setInverted(bool inverted);
    Q_INVOKABLE void toggleInverted();

    Q_INVOKABLE void clear();
    Q_INVOKABLE QString timestamp() const;
    Q_INVOKABLE void flush();

    QString filePath() const { return m_path; }

signals:
    void htmlChanged();
    void fontFamilyChanged();
    void fontSizeChanged();
    void invertedChanged();

private:
    void load();
    void save();

    QString m_dir;
    QString m_path;      // scratchpad.html
    QString m_oldPath;   // scratchpad.txt — migrated on load if the only thing there
    QString m_html;
    QString m_fontFamily = QStringLiteral("sans-serif");
    int m_fontSize = 16;
    bool m_inverted = false;
    QTimer m_saveTimer;
    QSettings *m_settings = nullptr;
};
