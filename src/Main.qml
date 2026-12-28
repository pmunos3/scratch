import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

ApplicationWindow {
    id: win
    width: 980
    height: 640
    minimumWidth: 560
    minimumHeight: 280
    visible: true
    title: backend.currentName === "" ? "Scratch" : "Scratch — " + backend.currentName

    readonly property bool effectiveLight: backend.inverted ? !theme.light : theme.light
    readonly property color effectiveBackground: backend.inverted ? theme.foreground : theme.background
    readonly property color effectiveForeground: backend.inverted ? theme.background : theme.foreground

    color: effectiveBackground

    Material.theme: effectiveLight ? Material.Light : Material.Dark
    Material.accent: theme.accent
    Material.background: effectiveBackground
    Material.foreground: effectiveForeground

    readonly property bool rightToLeft: Qt.application.layoutDirection === Qt.RightToLeft

    // Help, quit, close.
    Shortcut { sequence: "F1"; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "Ctrl+?"; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "Ctrl+Q"; onActivated: Qt.quit() }
    Shortcut { sequence: "Ctrl+W"; onActivated: Qt.quit() }

    // Pad editing.
    Shortcut { sequence: "Ctrl+K"; onActivated: backend.clear() }
    Shortcut { sequence: "Ctrl+D"; onActivated: pad.insertTimestamp() }

    // Formatting.
    Shortcut { sequence: "Ctrl+B"; onActivated: formatter.toggleBold(pad.textDocument, pad.selectionStart, pad.selectionEnd) }
    Shortcut { sequence: "Ctrl+I"; onActivated: formatter.toggleItalic(pad.textDocument, pad.selectionStart, pad.selectionEnd) }
    Shortcut { sequence: "Ctrl+U"; onActivated: formatter.toggleUnderline(pad.textDocument, pad.selectionStart, pad.selectionEnd) }

    // Font + appearance.
    Shortcut { sequence: "Ctrl+F"; onActivated: backend.cycleFontFamily() }
    Shortcut { sequences: ["Ctrl+=", "Ctrl++"]; onActivated: backend.bumpFontSize(2) }
    Shortcut { sequence: "Ctrl+-"; onActivated: backend.bumpFontSize(-2) }
    Shortcut { sequence: "Ctrl+0"; onActivated: backend.resetFontSize() }
    Shortcut { sequence: "Ctrl+T"; onActivated: backend.toggleInverted() }

    // Undo and redo.
    Shortcut { sequences: [StandardKey.Undo]; onActivated: pad.undo() }
    Shortcut { sequences: [StandardKey.Redo]; onActivated: pad.redo() }

    // Named-pad shortcuts.
    Shortcut { sequence: "Ctrl+N"; onActivated: backend.newPad() }
    Shortcut { sequence: "Ctrl+Tab"; onActivated: backend.nextPad() }
    Shortcut { sequence: "Ctrl+Shift+Tab"; onActivated: backend.prevPad() }
    Shortcut { sequence: "F2"; onActivated: renameDialog.openFor(backend.currentIndex) }
    Shortcut { sequence: "Ctrl+Shift+Delete"; onActivated: { if (backend.padNames.length > 1) deleteDialog.openFor(backend.currentIndex) } }

    RowLayout {
        anchors.fill: parent
        spacing: 0
        LayoutMirroring.enabled: win.rightToLeft
        LayoutMirroring.childrenInherit: true

        // Sidebar: pads list + new button.
        Rectangle {
            id: sidebar
            Layout.preferredWidth: 180
            Layout.fillHeight: true
            color: Qt.rgba(win.effectiveForeground.r, win.effectiveForeground.g, win.effectiveForeground.b, 0.06)

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: qsTr("Pads")
                        font.bold: true
                        font.pixelSize: 13
                        color: win.effectiveForeground
                        Layout.fillWidth: true
                    }
                    Button {
                        objectName: "newPadButton"
                        implicitWidth: 28
                        implicitHeight: 28
                        padding: 0
                        focusPolicy: Qt.NoFocus
                        flat: true
                        Material.roundedScale: Math.min(4, theme.radius)
                        background: Rectangle {
                            radius: Math.min(6, theme.radius)
                            color: parent.pressed ? Qt.darker(theme.accent, 1.2)
                                 : parent.hovered ? theme.accent
                                                  : Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.18)
                            border.color: theme.accent
                            border.width: 1
                        }
                        contentItem: Label {
                            text: "+"
                            color: parent.hovered || parent.pressed ? theme.accentForeground : theme.accent
                            font.pixelSize: 18
                            font.bold: true
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        onClicked: backend.newPad()
                        ToolTip.text: qsTr("New pad")
                        ToolTip.visible: hovered
                        ToolTip.delay: 400
                    }
                }

                ListView {
                    id: padList
                    objectName: "padList"
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    clip: true
                    model: backend.padNames
                    currentIndex: backend.currentIndex
                    boundsBehavior: Flickable.StopAtBounds
                    spacing: 2

                    delegate: ItemDelegate {
                        required property int index
                        required property string modelData
                        width: ListView.view.width
                        implicitHeight: 32
                        text: modelData
                        highlighted: index === backend.currentIndex
                        focusPolicy: Qt.NoFocus
                        Material.roundedScale: Math.min(4, theme.radius)
                        onClicked: backend.currentIndex = index
                        onDoubleClicked: renameDialog.openFor(index)
                    }
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            color: Qt.rgba(win.effectiveForeground.r, win.effectiveForeground.g, win.effectiveForeground.b, 0.1)
        }

        // Content: pad + footer.
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                TextArea {
                    id: pad
                    objectName: "pad"
                    textFormat: TextEdit.RichText
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true
                    focus: true
                    placeholderText: qsTr("Start typing. Everything is saved.")
                    color: win.effectiveForeground
                    font.family: backend.fontFamily
                    font.pixelSize: backend.fontSize

                    property bool syncing: false
                    property int wordCount: 0

                    function updateWordCount() {
                        var plain = getText(0, length).trim()
                        wordCount = plain.length === 0 ? 0 : plain.split(/\s+/).length
                    }

                    Component.onCompleted: {
                        syncing = true
                        text = backend.html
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
                            formatter.clearUndoStack(pad.textDocument)
                            pad.syncing = false
                            pad.updateWordCount()
                        }
                    }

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

            // Footer strip: word count left, hint right.
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 28
                color: "transparent"
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12

                    Label {
                        id: wordCountLabel
                        objectName: "wordCountLabel"
                        text: qsTr("%Ln words", "", pad.wordCount)
                        color: win.effectiveForeground
                        opacity: 0.4
                        font.pixelSize: 12
                        Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                    }
                    Item { Layout.fillWidth: true }
                    Label {
                        id: hint
                        objectName: "hint"
                        text: qsTr("F1 — Shortcuts")
                        color: win.effectiveForeground
                        opacity: 0.4
                        font.pixelSize: 12
                        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    }
                }
            }
        }
    }

    // Help popup.
    Popup {
        id: help
        objectName: "help"
        anchors.centerIn: Overlay.overlay
        modal: true
        focus: true
        padding: 24
        background: Rectangle {
            color: win.effectiveBackground
            border.color: theme.colors.selection
            radius: theme.radius
        }

        ColumnLayout {
            spacing: 8
            LayoutMirroring.enabled: win.rightToLeft
            LayoutMirroring.childrenInherit: true

            Repeater {
                model: [
                    { keys: "Ctrl+N",            action: qsTr("New pad") },
                    { keys: "Ctrl+Tab",          action: qsTr("Next pad") },
                    { keys: "Ctrl+Shift+Tab",    action: qsTr("Previous pad") },
                    { keys: "F2",                action: qsTr("Rename the current pad") },
                    { keys: "Ctrl+Shift+Delete", action: qsTr("Delete the current pad") },
                    { keys: "Ctrl+Z",            action: qsTr("Undo") },
                    { keys: "Ctrl+Shift+Z",      action: qsTr("Redo") },
                    { keys: "Ctrl+B",            action: qsTr("Bold the selection") },
                    { keys: "Ctrl+I",            action: qsTr("Italic the selection") },
                    { keys: "Ctrl+U",            action: qsTr("Underline the selection") },
                    { keys: "Ctrl+F",            action: qsTr("Cycle sans, serif, monospace") },
                    { keys: "Ctrl++ / Ctrl+-",   action: qsTr("Larger or smaller text") },
                    { keys: "Ctrl+0",            action: qsTr("Reset the text size") },
                    { keys: "Ctrl+T",            action: qsTr("Flip light and dark") },
                    { keys: "Ctrl+K",            action: qsTr("Clear the pad") },
                    { keys: "Ctrl+D",            action: qsTr("Insert the current date and time") },
                    { keys: "F1",                action: qsTr("Show or hide the shortcuts") },
                    { keys: "Ctrl+Q",            action: qsTr("Quit") }
                ]
                delegate: RowLayout {
                    required property var modelData
                    spacing: 24

                    Label {
                        Layout.preferredWidth: 160
                        text: modelData.keys
                        color: theme.accent
                        font.bold: true
                    }
                    Label {
                        text: modelData.action
                        color: win.effectiveForeground
                    }
                }
            }
        }
    }

    // Rename.
    Popup {
        id: renameDialog
        objectName: "renameDialog"
        anchors.centerIn: Overlay.overlay
        modal: true
        focus: true
        padding: 20
        property int targetIndex: -1
        background: Rectangle {
            color: win.effectiveBackground
            border.color: theme.colors.selection
            radius: theme.radius
        }

        function openFor(index) {
            targetIndex = index
            renameField.text = backend.padNames[index] || ""
            open()
            renameField.forceActiveFocus()
            renameField.selectAll()
        }

        function commit() {
            if (renameField.text.trim().length > 0 && renameDialog.targetIndex >= 0)
                backend.renamePad(renameDialog.targetIndex, renameField.text)
            renameDialog.close()
        }

        ColumnLayout {
            spacing: 12
            LayoutMirroring.enabled: win.rightToLeft
            LayoutMirroring.childrenInherit: true

            Label {
                text: qsTr("Rename pad")
                color: win.effectiveForeground
                font.bold: true
            }
            TextField {
                id: renameField
                objectName: "renameField"
                Layout.preferredWidth: 320
                color: win.effectiveForeground
                onAccepted: renameDialog.commit()
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Button {
                    text: qsTr("Cancel")
                    flat: true
                    onClicked: renameDialog.close()
                }
                Button {
                    text: qsTr("Rename")
                    highlighted: true
                    Material.roundedScale: theme.radius
                    onClicked: renameDialog.commit()
                }
            }
        }
    }

    // Delete confirm.
    Popup {
        id: deleteDialog
        objectName: "deleteDialog"
        anchors.centerIn: Overlay.overlay
        modal: true
        focus: true
        padding: 20
        property int targetIndex: -1
        background: Rectangle {
            color: win.effectiveBackground
            border.color: theme.colors.selection
            radius: theme.radius
        }

        function openFor(index) {
            targetIndex = index
            open()
        }

        ColumnLayout {
            spacing: 12
            LayoutMirroring.enabled: win.rightToLeft
            LayoutMirroring.childrenInherit: true

            Label {
                text: qsTr("Delete \"%1\"? This cannot be undone.").arg(deleteDialog.targetIndex >= 0 && deleteDialog.targetIndex < backend.padNames.length ? backend.padNames[deleteDialog.targetIndex] : "")
                color: win.effectiveForeground
                Layout.preferredWidth: 340
                wrapMode: Text.WordWrap
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Button {
                    text: qsTr("Cancel")
                    flat: true
                    onClicked: deleteDialog.close()
                }
                Button {
                    text: qsTr("Delete")
                    highlighted: true
                    Material.accent: theme.colors.red !== undefined ? theme.colors.red : theme.accent
                    Material.roundedScale: theme.radius
                    onClicked: {
                        backend.deletePad(deleteDialog.targetIndex)
                        deleteDialog.close()
                    }
                }
            }
        }
    }
}
