import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

ApplicationWindow {
    id: win
    width: 820
    height: 640
    minimumWidth: 400
    minimumHeight: 240
    visible: true
    title: "Scratch"
    color: theme.background

    Material.theme: theme.light ? Material.Light : Material.Dark
    Material.accent: theme.accent
    Material.background: theme.background
    Material.foreground: theme.foreground

    readonly property bool rightToLeft: Qt.application.layoutDirection === Qt.RightToLeft

    // Two separate Shortcuts so the offscreen look tool can open help with --keys F1.
    Shortcut { sequence: "F1"; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "Ctrl+?"; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "Ctrl+Q"; onActivated: Qt.quit() }
    Shortcut { sequence: "Ctrl+W"; onActivated: Qt.quit() }
    Shortcut { sequence: "Ctrl+K"; onActivated: backend.clear() }
    Shortcut { sequence: "Ctrl+D"; onActivated: pad.insertTimestamp() }

    // Text formatting on the selection.
    Shortcut { sequence: "Ctrl+B"; onActivated: formatter.toggleBold(pad.textDocument, pad.selectionStart, pad.selectionEnd) }
    Shortcut { sequence: "Ctrl+I"; onActivated: formatter.toggleItalic(pad.textDocument, pad.selectionStart, pad.selectionEnd) }
    Shortcut { sequence: "Ctrl+U"; onActivated: formatter.toggleUnderline(pad.textDocument, pad.selectionStart, pad.selectionEnd) }

    // Font family and size.
    Shortcut { sequence: "Ctrl+F"; onActivated: backend.cycleFontFamily() }
    // Ctrl+= is what you get without holding Shift for +, and both arrive here.
    Shortcut { sequences: ["Ctrl+=", "Ctrl++"]; onActivated: backend.bumpFontSize(2) }
    Shortcut { sequence: "Ctrl+-"; onActivated: backend.bumpFontSize(-2) }
    Shortcut { sequence: "Ctrl+0"; onActivated: backend.resetFontSize() }

    // Undo and redo. The TextArea's QTextDocument keeps its own stack; the
    // Shortcuts call it even when focus is somewhere else in the window.
    Shortcut { sequences: [StandardKey.Undo]; onActivated: pad.undo() }
    Shortcut { sequences: [StandardKey.Redo]; onActivated: pad.redo() }

    Item {
        anchors.fill: parent
        LayoutMirroring.enabled: win.rightToLeft
        LayoutMirroring.childrenInherit: true

        Label {
            id: wordCountLabel
            objectName: "wordCountLabel"
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: 12
            text: qsTr("%Ln words", "", pad.wordCount)
            color: theme.foreground
            opacity: 0.4
            font.pixelSize: 12
        }

        Label {
            id: hint
            objectName: "hint"
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 12
            text: qsTr("F1 — Shortcuts")
            color: theme.foreground
            opacity: 0.4
            font.pixelSize: 12
        }

        ScrollView {
            anchors.fill: parent
            anchors.margins: 16
            anchors.bottomMargin: 36
            clip: true

            TextArea {
                id: pad
                objectName: "pad"
                textFormat: TextEdit.RichText
                wrapMode: TextEdit.Wrap
                selectByMouse: true
                focus: true
                placeholderText: qsTr("Start typing. Everything is saved.")
                color: theme.foreground
                font.family: backend.fontFamily
                font.pixelSize: backend.fontSize

                // Guard against a save-reload-save loop: when one side pushes,
                // the other does not react.
                property bool syncing: false

                // Live word count. `getText` with RichText strips the markup,
                // so one Unicode-aware split counts what the writer sees.
                property int wordCount: 0
                function updateWordCount() {
                    var plain = getText(0, length).trim()
                    wordCount = plain.length === 0 ? 0 : plain.split(/\s+/).length
                }

                Component.onCompleted: {
                    syncing = true
                    text = backend.html
                    // Setting text pushes one entry onto the undo stack; drop
                    // it so the first Ctrl+Z does not wipe the pad.
                    formatter.clearUndoStack(pad.textDocument)
                    syncing = false
                    updateWordCount()
                }

                Connections {
                    target: backend
                    function onHtmlChanged() {
                        if (pad.syncing) return
                        if (pad.text === backend.html) return
                        pad.syncing = true
                        pad.text = backend.html
                        pad.syncing = false
                    }
                }

                // Function form silences Qt 6.12's "too many arguments"
                // warning on `textChanged`. Guard the push so the backend's
                // own htmlChanged signal (fired synchronously below) does not
                // drive a re-set of this pad, which would reparse the HTML
                // and nuke the undo stack.
                onTextChanged: function () {
                    if (syncing) return
                    syncing = true
                    backend.setHtml(getFormattedText(0, length, TextEdit.RichText))
                    syncing = false
                    updateWordCount()
                }

                function insertTimestamp() {
                    insert(cursorPosition, backend.timestamp() + " ")
                }
            }
        }
    }

    Popup {
        id: help
        objectName: "help"
        anchors.centerIn: Overlay.overlay
        modal: true
        focus: true
        padding: 24
        background: Rectangle {
            color: theme.background
            border.color: theme.colors.selection
            radius: theme.radius
        }

        ColumnLayout {
            spacing: 8
            LayoutMirroring.enabled: win.rightToLeft
            LayoutMirroring.childrenInherit: true

            Repeater {
                model: [
                    { keys: "Ctrl+Z", action: qsTr("Undo") },
                    { keys: "Ctrl+Shift+Z", action: qsTr("Redo") },
                    { keys: "Ctrl+B", action: qsTr("Bold the selection") },
                    { keys: "Ctrl+I", action: qsTr("Italic the selection") },
                    { keys: "Ctrl+U", action: qsTr("Underline the selection") },
                    { keys: "Ctrl+F", action: qsTr("Cycle sans, serif, monospace") },
                    { keys: "Ctrl++ / Ctrl+-", action: qsTr("Larger or smaller text") },
                    { keys: "Ctrl+0", action: qsTr("Reset the text size") },
                    { keys: "Ctrl+K", action: qsTr("Clear the pad") },
                    { keys: "Ctrl+D", action: qsTr("Insert the current date and time") },
                    { keys: "F1", action: qsTr("Show or hide the shortcuts") },
                    { keys: "Ctrl+Q", action: qsTr("Quit") }
                ]
                delegate: RowLayout {
                    required property var modelData
                    spacing: 24

                    Label {
                        Layout.preferredWidth: 150
                        text: modelData.keys
                        color: theme.accent
                        font.bold: true
                    }
                    Label { text: modelData.action }
                }
            }
        }
    }
}
