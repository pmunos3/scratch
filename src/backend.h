#pragma once

#include <QObject>
#include <QSettings>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QVector>

// One pad in the user's collection: a stable id (its filename), a display
// name, and the HTML they have typed into it.
struct Pad {
    QString id;
    QString name;
    QString html;
    bool pinned = false;
    // Optional per-pad overrides. Empty / 0 means fall back to the global
    // defaults in settings.ini.
    QString fontFamily;
    int fontSize = 0;
};

// Holds every pad, which one is current, and the font / inverted preferences
// shared across them. The current pad's HTML is debounced-saved; the manifest
// is written out as soon as the list changes.
class Backend : public QObject {
    Q_OBJECT
    Q_PROPERTY(QStringList padNames READ padNames NOTIFY padsChanged)
    Q_PROPERTY(QVariantList padPinned READ padPinned NOTIFY padsChanged)
    Q_PROPERTY(int currentIndex READ currentIndex WRITE setCurrentIndex NOTIFY currentIndexChanged)
    Q_PROPERTY(QString currentName READ currentName NOTIFY currentIndexChanged)
    Q_PROPERTY(QString html READ html NOTIFY htmlChanged)
    Q_PROPERTY(QString fontFamily READ fontFamily WRITE setFontFamily NOTIFY fontFamilyChanged)
    Q_PROPERTY(int fontSize READ fontSize WRITE setFontSize NOTIFY fontSizeChanged)
    Q_PROPERTY(bool inverted READ inverted WRITE setInverted NOTIFY invertedChanged)

public:
    explicit Backend(const QString &storageDir = {}, QObject *parent = nullptr);
    ~Backend() override;

    QStringList padNames() const;
    QVariantList padPinned() const;
    int currentIndex() const { return m_currentIndex; }
    void setCurrentIndex(int index);
    QString currentName() const;
    QString html() const;
    Q_INVOKABLE void setHtml(const QString &html);

    // Pad management.
    Q_INVOKABLE void newPad();
    Q_INVOKABLE void renamePad(int index, const QString &name);
    Q_INVOKABLE void deletePad(int index);
    Q_INVOKABLE void nextPad();
    Q_INVOKABLE void prevPad();
    Q_INVOKABLE void togglePin(int index);
    Q_INVOKABLE void movePad(int from, int to);

    // Search returns a list of {name, index, snippet} for pads whose
    // plain text contains `needle` (case-insensitive).
    Q_INVOKABLE QVariantList searchPads(const QString &needle) const;

    // Dumps the current pad's QTextDocument as GitHub-flavored Markdown.
    Q_INVOKABLE QString exportMarkdown() const;
    Q_INVOKABLE bool writeMarkdownTo(const QString &path) const;

    // Font prefs — resolve per-pad overrides, falling back to the global default.
    QString fontFamily() const;
    void setFontFamily(const QString &family);
    Q_INVOKABLE void cycleFontFamily();

    int fontSize() const;
    void setFontSize(int size);
    Q_INVOKABLE void bumpFontSize(int delta);
    Q_INVOKABLE void resetFontSize();

    // Light/dark inversion.
    bool inverted() const { return m_inverted; }
    void setInverted(bool inverted);
    Q_INVOKABLE void toggleInverted();

    // Current-pad convenience.
    Q_INVOKABLE void clear();
    Q_INVOKABLE QString timestamp() const;
    Q_INVOKABLE void flush();

    // For tests.
    QString padsDirectory() const { return m_padsDir; }
    int padCount() const { return m_pads.size(); }

signals:
    void padsChanged();
    void currentIndexChanged();
    void htmlChanged();
    void fontFamilyChanged();
    void fontSizeChanged();
    void invertedChanged();

private:
    void load();
    void saveCurrentHtml();
    void saveManifest();
    void migrateLegacyIfNeeded();
    QString padPath(const QString &id) const;

    QString m_dir;
    QString m_padsDir;
    QString m_manifestPath;
    QVector<Pad> m_pads;
    int m_currentIndex = 0;
    QString m_fontFamily = QStringLiteral("sans-serif");
    int m_fontSize = 16;
    bool m_inverted = false;
    QTimer m_saveTimer;
    QSettings *m_settings = nullptr;
};
