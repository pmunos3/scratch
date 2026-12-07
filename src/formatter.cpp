#include "formatter.h"

#include <QFont>
#include <QQuickTextDocument>
#include <QTextCharFormat>
#include <QTextCursor>
#include <QTextDocument>
#include <algorithm>

namespace {

// A cursor spanning [start, end] on the document the QML TextArea owns.
// Returns a null cursor when the selection is empty, or the document missing.
QTextCursor selection(QQuickTextDocument *doc, int start, int end) {
    if (!doc || !doc->textDocument() || start == end)
        return {};
    QTextCursor c(doc->textDocument());
    c.setPosition(std::min(start, end));
    c.setPosition(std::max(start, end), QTextCursor::KeepAnchor);
    return c;
}

} // namespace

void Formatter::toggleBold(QQuickTextDocument *doc, int start, int end) {
    QTextCursor c = selection(doc, start, end);
    if (c.isNull())
        return;
    // The format at the anchor stands for the whole run; good enough for a
    // scratchpad and matches what every rich-text editor does.
    const bool already = c.charFormat().fontWeight() > QFont::Normal;
    QTextCharFormat f;
    f.setFontWeight(already ? QFont::Normal : QFont::Bold);
    c.mergeCharFormat(f);
}

void Formatter::toggleItalic(QQuickTextDocument *doc, int start, int end) {
    QTextCursor c = selection(doc, start, end);
    if (c.isNull())
        return;
    QTextCharFormat f;
    f.setFontItalic(!c.charFormat().fontItalic());
    c.mergeCharFormat(f);
}

void Formatter::toggleUnderline(QQuickTextDocument *doc, int start, int end) {
    QTextCursor c = selection(doc, start, end);
    if (c.isNull())
        return;
    QTextCharFormat f;
    f.setFontUnderline(!c.charFormat().fontUnderline());
    c.mergeCharFormat(f);
}

void Formatter::clearUndoStack(QQuickTextDocument *doc) {
    if (!doc || !doc->textDocument())
        return;
    doc->textDocument()->clearUndoRedoStacks();
}
