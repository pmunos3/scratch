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

    // Drops the editor's undo and redo stacks: called after the pad loads
    // the saved text so the first Ctrl+Z does not undo past the load.
    Q_INVOKABLE void clearUndoStack(QQuickTextDocument *doc);
};
