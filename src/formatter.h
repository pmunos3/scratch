#pragma once

#include <QObject>

class QQuickTextDocument;

// Toggle bold, italic, or underline on a selection in a QML TextArea.
// Reaches into the editor's underlying QTextDocument through the
// QQuickTextDocument the TextArea exposes as `textDocument`.
class Formatter : public QObject {
    Q_OBJECT

public:
    explicit Formatter(QObject *parent = nullptr) : QObject(parent) {}

    Q_INVOKABLE void toggleBold(QQuickTextDocument *doc, int start, int end);
    Q_INVOKABLE void toggleItalic(QQuickTextDocument *doc, int start, int end);
    Q_INVOKABLE void toggleUnderline(QQuickTextDocument *doc, int start, int end);

    // Block-level: level 0 means paragraph, 1-3 the matching heading size.
    Q_INVOKABLE void setBlockHeading(QQuickTextDocument *doc, int cursorPos, int level);

    // Lists: style 0 removes the list, 1 = disc bullets, 2 = decimal.
    Q_INVOKABLE void setBlockList(QQuickTextDocument *doc, int cursorPos, int style);

    // Insert a checklist prefix at the start of the line under cursorPos:
    // empty box on first use, toggles ☐ ↔ ☑ on later uses.
    Q_INVOKABLE void toggleCheckItem(QQuickTextDocument *doc, int cursorPos);

    // Background highlight on the selection.
    Q_INVOKABLE void toggleHighlight(QQuickTextDocument *doc, int start, int end, const QString &color);

    // Foreground color on the selection.
    Q_INVOKABLE void setTextColor(QQuickTextDocument *doc, int start, int end, const QString &color);

    // Drops the editor's undo and redo stacks: called after the pad loads
    // the saved text so the first Ctrl+Z does not undo past the load.
    Q_INVOKABLE void clearUndoStack(QQuickTextDocument *doc);
};
