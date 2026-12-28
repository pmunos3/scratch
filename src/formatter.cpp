#include "formatter.h"

#include <QColor>
#include <QFont>
#include <QQuickTextDocument>
#include <QTextBlockFormat>
#include <QTextCharFormat>
#include <QTextCursor>
#include <QTextDocument>
#include <QTextList>
#include <QTextListFormat>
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

void Formatter::setBlockHeading(QQuickTextDocument *doc, int cursorPos, int level) {
    if (!doc || !doc->textDocument())
        return;
    QTextCursor c(doc->textDocument());
    c.setPosition(cursorPos);
    QTextBlockFormat bf = c.blockFormat();
    QTextCharFormat cf = c.charFormat();
    // Headings vary by size: 2.0×, 1.5×, 1.2×; paragraph resets to 1.0× and
    // normal weight so the Paragraph button is a clean escape hatch.
    static const double sizes[] = {1.0, 2.0, 1.5, 1.2};
    const int clamped = std::clamp(level, 0, 3);
    bf.setHeadingLevel(level > 0 ? clamped : 0);
    cf.setFontWeight(level > 0 ? QFont::Bold : QFont::Normal);
    cf.setProperty(QTextFormat::FontSizeAdjustment, 0);
    cf.setFontPointSize(0);
    cf.setProperty(QTextFormat::FontPointSize, QVariant()); // clear
    // Apply via the merged block + char format so the whole block styles up.
    c.select(QTextCursor::BlockUnderCursor);
    QTextCharFormat applied = cf;
    applied.setFontWeight(level > 0 ? QFont::Bold : QFont::Normal);
    applied.setFontPointSize(16.0 * sizes[clamped]);
    c.mergeCharFormat(applied);
    c.setBlockFormat(bf);
}

void Formatter::setBlockList(QQuickTextDocument *doc, int cursorPos, int style) {
    if (!doc || !doc->textDocument())
        return;
    QTextCursor c(doc->textDocument());
    c.setPosition(cursorPos);
    QTextList *existing = c.currentList();
    if (style == 0) {
        // Remove the list by detaching the block from it.
        if (existing) {
            QTextBlockFormat bf = c.blockFormat();
            bf.setIndent(0);
            bf.setObjectIndex(-1);
            c.setBlockFormat(bf);
        }
        return;
    }
    QTextListFormat lf;
    lf.setStyle(style == 2 ? QTextListFormat::ListDecimal : QTextListFormat::ListDisc);
    if (existing)
        existing->setFormat(lf);
    else
        c.createList(lf);
}

void Formatter::toggleCheckItem(QQuickTextDocument *doc, int cursorPos) {
    if (!doc || !doc->textDocument())
        return;
    QTextCursor c(doc->textDocument());
    c.setPosition(cursorPos);
    c.movePosition(QTextCursor::StartOfBlock);
    c.movePosition(QTextCursor::EndOfBlock, QTextCursor::KeepAnchor);
    const QString line = c.selectedText();
    QString replacement;
    if (line.startsWith(QStringLiteral(u"☐ ")))
        replacement = QStringLiteral(u"☑ ") + line.mid(2);
    else if (line.startsWith(QStringLiteral(u"☑ ")))
        replacement = QStringLiteral(u"☐ ") + line.mid(2);
    else
        replacement = QStringLiteral(u"☐ ") + line;
    c.insertText(replacement);
}

void Formatter::toggleHighlight(QQuickTextDocument *doc, int start, int end, const QString &color) {
    QTextCursor c = selection(doc, start, end);
    if (c.isNull())
        return;
    const QColor target(color.isEmpty() ? QStringLiteral("#fff176") : color);
    QTextCharFormat f;
    // Toggle: if the whole run already has that highlight, clear it.
    if (c.charFormat().background().color() == target)
        f.setBackground(Qt::transparent);
    else
        f.setBackground(target);
    c.mergeCharFormat(f);
}

void Formatter::setTextColor(QQuickTextDocument *doc, int start, int end, const QString &color) {
    QTextCursor c = selection(doc, start, end);
    if (c.isNull())
        return;
    QTextCharFormat f;
    if (color.isEmpty())
        f.setForeground(QBrush()); // reset
    else
        f.setForeground(QColor(color));
    c.mergeCharFormat(f);
}

void Formatter::clearUndoStack(QQuickTextDocument *doc) {
    if (!doc || !doc->textDocument())
        return;
    doc->textDocument()->clearUndoRedoStacks();
}
