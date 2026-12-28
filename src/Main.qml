import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Dialogs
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

    // Help, about, quit, close.
    Shortcut { sequence: "F1"; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "Ctrl+?"; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "Ctrl+Shift+A"; onActivated: aboutDialog.opened ? aboutDialog.close() : aboutDialog.open() }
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
    Shortcut { sequence: "Ctrl+Shift+P"; onActivated: backend.togglePin(backend.currentIndex) }

    // Block-level formatting.
    Shortcut { sequence: "Ctrl+Alt+1"; onActivated: formatter.setBlockHeading(pad.textDocument, pad.cursorPosition, 1) }
    Shortcut { sequence: "Ctrl+Alt+2"; onActivated: formatter.setBlockHeading(pad.textDocument, pad.cursorPosition, 2) }
    Shortcut { sequence: "Ctrl+Alt+3"; onActivated: formatter.setBlockHeading(pad.textDocument, pad.cursorPosition, 3) }
    Shortcut { sequence: "Ctrl+Alt+0"; onActivated: formatter.setBlockHeading(pad.textDocument, pad.cursorPosition, 0) }
    Shortcut { sequence: "Ctrl+Shift+8"; onActivated: formatter.setBlockList(pad.textDocument, pad.cursorPosition, 1) }
    Shortcut { sequence: "Ctrl+Shift+7"; onActivated: formatter.setBlockList(pad.textDocument, pad.cursorPosition, 2) }
    Shortcut { sequence: "Ctrl+Shift+9"; onActivated: formatter.toggleCheckItem(pad.textDocument, pad.cursorPosition) }
    Shortcut { sequence: "Ctrl+H"; onActivated: formatter.toggleHighlight(pad.textDocument, pad.selectionStart, pad.selectionEnd, "#fff176") }
    // Export the current pad as Markdown.
    Shortcut { sequence: "Ctrl+E"; onActivated: exportDialog.open() }
    // Open search across pads.
    Shortcut { sequences: ["Ctrl+/", "Ctrl+F2"]; onActivated: search.open() }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        LayoutMirroring.enabled: win.rightToLeft
        LayoutMirroring.childrenInherit: true

        // Title bar: app name + current pad + About button.
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            color: Qt.rgba(win.effectiveForeground.r, win.effectiveForeground.g, win.effectiveForeground.b, 0.04)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 8
                spacing: 10

                Image {
                    source: "qrc:/scratch.svg"
                    sourceSize.width: 22
                    sourceSize.height: 22
                    Layout.preferredWidth: 22
                    Layout.preferredHeight: 22
                }
                Label {
                    text: "Scratch"
                    color: win.effectiveForeground
                    font.bold: true
                    font.pixelSize: 14
                }
                Label {
                    visible: backend.currentName.length > 0
                    text: "— " + backend.currentName
                    color: win.effectiveForeground
                    opacity: 0.6
                    font.pixelSize: 13
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Item { visible: backend.currentName.length === 0; Layout.fillWidth: true }

                Button {
                    objectName: "aboutButton"
                    implicitHeight: 24
                    implicitWidth: versionLabel.implicitWidth + 20
                    padding: 0
                    focusPolicy: Qt.NoFocus
                    flat: true
                    background: Rectangle {
                        radius: 12
                        color: parent.pressed ? Qt.darker(theme.accent, 1.2)
                             : parent.hovered ? theme.accent
                                              : Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.2)
                        border.color: theme.accent
                        border.width: 1
                    }
                    contentItem: Label {
                        id: versionLabel
                        text: "v" + Qt.application.version
                        color: parent.hovered || parent.pressed ? theme.accentForeground : theme.accent
                        font.pixelSize: 11
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    onClicked: aboutDialog.open()
                    ToolTip.text: qsTr("About Scratch (Ctrl+Shift+A)")
                    ToolTip.visible: hovered
                    ToolTip.delay: 400
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: Qt.rgba(win.effectiveForeground.r, win.effectiveForeground.g, win.effectiveForeground.b, 0.08)
            }
        }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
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

                    delegate: Item {
                        id: padRow
                        required property int index
                        required property string modelData
                        width: ListView.view.width
                        height: 32
                        z: dragArea.drag.active ? 2 : 1

                        ItemDelegate {
                            id: padItem
                            anchors.fill: parent
                            text: ""
                            highlighted: padRow.index === backend.currentIndex
                            focusPolicy: Qt.NoFocus
                            Material.roundedScale: Math.min(4, theme.radius)
                            onClicked: backend.currentIndex = padRow.index
                            onDoubleClicked: renameDialog.openFor(padRow.index)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 6
                                spacing: 6

                                Label {
                                    text: "★"
                                    color: theme.accent
                                    font.pixelSize: 13
                                    visible: backend.padPinned[padRow.index] === true
                                }
                                Label {
                                    text: padRow.modelData
                                    color: win.effectiveForeground
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Button {
                                    text: backend.padPinned[padRow.index] ? "★" : "☆"
                                    flat: true
                                    focusPolicy: Qt.NoFocus
                                    implicitWidth: 22
                                    implicitHeight: 22
                                    padding: 0
                                    visible: padItem.hovered || backend.padPinned[padRow.index]
                                    opacity: backend.padPinned[padRow.index] ? 0.0 : 1.0
                                    ToolTip.text: qsTr("Pin or unpin the pad (Ctrl+Shift+P)")
                                    ToolTip.visible: hovered
                                    ToolTip.delay: 400
                                    contentItem: Label {
                                        text: parent.text
                                        color: theme.accent
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    onClicked: backend.togglePin(padRow.index)
                                }
                            }
                        }

                        MouseArea {
                            id: dragArea
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: 14
                            cursorShape: Qt.SizeVerCursor
                            drag.target: padItem
                            drag.axis: Drag.YAxis
                            drag.minimumY: -padRow.height
                            drag.maximumY: padList.contentHeight
                            onReleased: {
                                var newIndex = Math.round(padItem.y / (padRow.height + padList.spacing))
                                var target = Math.max(0, Math.min(padList.count - 1, padRow.index + newIndex))
                                padItem.y = 0
                                if (target !== padRow.index)
                                    backend.movePad(padRow.index, target)
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            color: Qt.rgba(win.effectiveForeground.r, win.effectiveForeground.g, win.effectiveForeground.b, 0.1)
        }

        // Content: toolbar + pad + footer.
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // Formatting toolbar.
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 36
                color: Qt.rgba(win.effectiveForeground.r, win.effectiveForeground.g, win.effectiveForeground.b, 0.035)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 2

                    Repeater {
                        model: [
                            { label: "B",  action: "bold",   tip: qsTr("Bold the selection"),      bold: true,  italic: false },
                            { label: "I",  action: "italic", tip: qsTr("Italic the selection"),    bold: false, italic: true },
                            { label: "U",  action: "under",  tip: qsTr("Underline the selection"), bold: false, italic: false, underline: true }
                        ]
                        delegate: ToolButton {
                            required property var modelData
                            text: modelData.label
                            focusPolicy: Qt.NoFocus
                            implicitWidth: 28
                            implicitHeight: 28
                            font.bold: modelData.bold === true
                            font.italic: modelData.italic === true
                            font.underline: modelData.underline === true
                            ToolTip.text: modelData.tip
                            ToolTip.visible: hovered
                            ToolTip.delay: 400
                            onClicked: {
                                if (modelData.action === "bold")
                                    formatter.toggleBold(pad.textDocument, pad.selectionStart, pad.selectionEnd)
                                else if (modelData.action === "italic")
                                    formatter.toggleItalic(pad.textDocument, pad.selectionStart, pad.selectionEnd)
                                else
                                    formatter.toggleUnderline(pad.textDocument, pad.selectionStart, pad.selectionEnd)
                            }
                        }
                    }

                    Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 20; color: Qt.rgba(win.effectiveForeground.r, win.effectiveForeground.g, win.effectiveForeground.b, 0.12); Layout.leftMargin: 6; Layout.rightMargin: 6 }

                    Repeater {
                        model: [
                            { label: "H1", level: 1, tip: qsTr("Heading 1") },
                            { label: "H2", level: 2, tip: qsTr("Heading 2") },
                            { label: "H3", level: 3, tip: qsTr("Heading 3") },
                            { label: "¶",  level: 0, tip: qsTr("Paragraph") }
                        ]
                        delegate: ToolButton {
                            required property var modelData
                            text: modelData.label
                            focusPolicy: Qt.NoFocus
                            implicitWidth: 30
                            implicitHeight: 28
                            font.pixelSize: modelData.level === 0 ? 14 : 11
                            font.bold: modelData.level > 0
                            ToolTip.text: modelData.tip
                            ToolTip.visible: hovered
                            ToolTip.delay: 400
                            onClicked: formatter.setBlockHeading(pad.textDocument, pad.cursorPosition, modelData.level)
                        }
                    }

                    Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 20; color: Qt.rgba(win.effectiveForeground.r, win.effectiveForeground.g, win.effectiveForeground.b, 0.12); Layout.leftMargin: 6; Layout.rightMargin: 6 }

                    ToolButton {
                        text: "•"
                        focusPolicy: Qt.NoFocus
                        implicitWidth: 28
                        implicitHeight: 28
                        font.pixelSize: 18
                        ToolTip.text: qsTr("Bulleted list")
                        ToolTip.visible: hovered
                        ToolTip.delay: 400
                        onClicked: formatter.setBlockList(pad.textDocument, pad.cursorPosition, 1)
                    }
                    ToolButton {
                        text: "1."
                        focusPolicy: Qt.NoFocus
                        implicitWidth: 28
                        implicitHeight: 28
                        font.pixelSize: 12
                        ToolTip.text: qsTr("Numbered list")
                        ToolTip.visible: hovered
                        ToolTip.delay: 400
                        onClicked: formatter.setBlockList(pad.textDocument, pad.cursorPosition, 2)
                    }
                    ToolButton {
                        text: "☐"
                        focusPolicy: Qt.NoFocus
                        implicitWidth: 28
                        implicitHeight: 28
                        font.pixelSize: 15
                        ToolTip.text: qsTr("Checklist item")
                        ToolTip.visible: hovered
                        ToolTip.delay: 400
                        onClicked: formatter.toggleCheckItem(pad.textDocument, pad.cursorPosition)
                    }

                    Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 20; color: Qt.rgba(win.effectiveForeground.r, win.effectiveForeground.g, win.effectiveForeground.b, 0.12); Layout.leftMargin: 6; Layout.rightMargin: 6 }

                    ToolButton {
                        implicitWidth: 28
                        implicitHeight: 28
                        focusPolicy: Qt.NoFocus
                        ToolTip.text: qsTr("Highlight")
                        ToolTip.visible: hovered
                        ToolTip.delay: 400
                        contentItem: Rectangle {
                            anchors.centerIn: parent
                            width: 16; height: 10; radius: 2
                            color: "#fff176"
                        }
                        onClicked: formatter.toggleHighlight(pad.textDocument, pad.selectionStart, pad.selectionEnd, "#fff176")
                    }

                    // A small swatch picker for text color.
                    Repeater {
                        model: [
                            { color: "",         tip: qsTr("Reset text color"), swatch: false },
                            { color: "#ef5350",  tip: qsTr("Red text"),         swatch: true  },
                            { color: "#42a5f5",  tip: qsTr("Blue text"),        swatch: true  },
                            { color: "#66bb6a",  tip: qsTr("Green text"),       swatch: true  }
                        ]
                        delegate: ToolButton {
                            required property var modelData
                            implicitWidth: 24
                            implicitHeight: 28
                            focusPolicy: Qt.NoFocus
                            ToolTip.text: modelData.tip
                            ToolTip.visible: hovered
                            ToolTip.delay: 400
                            contentItem: Item {
                                Rectangle {
                                    anchors.centerIn: parent
                                    visible: modelData.swatch
                                    width: 12; height: 12; radius: 6
                                    color: modelData.color
                                }
                                Label {
                                    anchors.centerIn: parent
                                    visible: !modelData.swatch
                                    text: "A"
                                    color: win.effectiveForeground
                                    font.pixelSize: 12
                                }
                            }
                            onClicked: formatter.setTextColor(pad.textDocument, pad.selectionStart, pad.selectionEnd, modelData.color)
                        }
                    }

                    Item { Layout.fillWidth: true }

                    ToolButton {
                        text: qsTr("Search")
                        focusPolicy: Qt.NoFocus
                        implicitHeight: 28
                        font.pixelSize: 11
                        ToolTip.text: qsTr("Search across pads (Ctrl+/)")
                        ToolTip.visible: hovered
                        ToolTip.delay: 400
                        onClicked: search.open()
                    }
                    ToolButton {
                        text: qsTr("Export MD")
                        focusPolicy: Qt.NoFocus
                        implicitHeight: 28
                        font.pixelSize: 11
                        ToolTip.text: qsTr("Export as Markdown (Ctrl+E)")
                        ToolTip.visible: hovered
                        ToolTip.delay: 400
                        onClicked: exportDialog.open()
                    }
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: Qt.rgba(win.effectiveForeground.r, win.effectiveForeground.g, win.effectiveForeground.b, 0.08)
                }
            }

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
                    { keys: "Ctrl+Shift+P",      action: qsTr("Pin or unpin the pad") },
                    { keys: "Ctrl+/",            action: qsTr("Search across pads") },
                    { keys: "Ctrl+E",            action: qsTr("Export as Markdown") },
                    { keys: "Ctrl+Alt+1/2/3",    action: qsTr("Heading 1, 2, or 3") },
                    { keys: "Ctrl+Alt+0",        action: qsTr("Paragraph") },
                    { keys: "Ctrl+Shift+8",      action: qsTr("Bulleted list") },
                    { keys: "Ctrl+Shift+7",      action: qsTr("Numbered list") },
                    { keys: "Ctrl+Shift+9",      action: qsTr("Checklist item") },
                    { keys: "Ctrl+H",            action: qsTr("Highlight the selection") },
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
                    { keys: "Ctrl+Shift+A",      action: qsTr("About Scratch") },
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

    // Search across pads.
    Popup {
        id: search
        objectName: "searchPopup"
        anchors.centerIn: Overlay.overlay
        modal: true
        focus: true
        padding: 16
        width: 520
        background: Rectangle {
            color: win.effectiveBackground
            border.color: theme.colors.selection
            radius: theme.radius
        }
        property var results: []
        function run() { results = backend.searchPads(searchField.text); }

        ColumnLayout {
            anchors.fill: parent
            spacing: 10
            LayoutMirroring.enabled: win.rightToLeft
            LayoutMirroring.childrenInherit: true

            Label {
                text: qsTr("Search across pads")
                color: win.effectiveForeground
                font.bold: true
            }
            TextField {
                id: searchField
                objectName: "searchField"
                Layout.fillWidth: true
                placeholderText: qsTr("Type to filter pads by name or content")
                color: win.effectiveForeground
                onTextChanged: search.run()
                onAccepted: {
                    if (search.results.length > 0) {
                        backend.currentIndex = search.results[0].index
                        search.close()
                    }
                }
            }
            Label {
                visible: search.results.length === 0 && searchField.text.length > 0
                text: qsTr("No pad matched.")
                color: win.effectiveForeground
                opacity: 0.6
            }
            ListView {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(320, Math.max(0, search.results.length) * 48)
                visible: search.results.length > 0
                clip: true
                model: search.results
                spacing: 4
                delegate: ItemDelegate {
                    required property var modelData
                    width: ListView.view.width
                    highlighted: modelData.index === backend.currentIndex
                    contentItem: ColumnLayout {
                        spacing: 2
                        Label {
                            text: (modelData.pinned ? "★ " : "") + modelData.name
                            color: win.effectiveForeground
                            font.bold: true
                        }
                        Label {
                            text: modelData.snippet
                            color: win.effectiveForeground
                            opacity: 0.7
                            font.pixelSize: 11
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                            visible: text.length > 0
                        }
                    }
                    onClicked: {
                        backend.currentIndex = modelData.index
                        search.close()
                    }
                }
            }
        }
    }

    // Export current pad as Markdown.
    FileDialog {
        id: exportDialog
        objectName: "exportDialog"
        title: qsTr("Export %1 as Markdown").arg(backend.currentName)
        fileMode: FileDialog.SaveFile
        nameFilters: [qsTr("Markdown files (*.md)"), qsTr("All files (*)")]
        defaultSuffix: "md"
        currentFile: "file://" + (backend.currentName.length > 0
            ? backend.currentName.replace(/[\/\\:*?\x22<>|]/g, "_") + ".md"
            : "scratch.md")
        onAccepted: backend.writeMarkdownTo(selectedFile)
    }

    // About popup.
    Popup {
        id: aboutDialog
        objectName: "aboutDialog"
        anchors.centerIn: Overlay.overlay
        modal: true
        focus: true
        padding: 28
        background: Rectangle {
            color: win.effectiveBackground
            border.color: theme.colors.selection
            radius: theme.radius
        }

        ColumnLayout {
            spacing: 14
            LayoutMirroring.enabled: win.rightToLeft
            LayoutMirroring.childrenInherit: true

            Image {
                source: "qrc:/scratch.svg"
                sourceSize.width: 96
                sourceSize.height: 96
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 96
                Layout.preferredHeight: 96
            }

            Label {
                text: "Scratch"
                color: win.effectiveForeground
                font.bold: true
                font.pixelSize: 20
                Layout.alignment: Qt.AlignHCenter
            }

            Label {
                text: qsTr("Version %1").arg(Qt.application.version)
                color: win.effectiveForeground
                opacity: 0.7
                font.pixelSize: 13
                Layout.alignment: Qt.AlignHCenter
            }

            Label {
                text: qsTr("A persistent scratchpad for Omarchy.\nMany named pads in one window, autosaved.")
                color: win.effectiveForeground
                opacity: 0.8
                font.pixelSize: 12
                horizontalAlignment: Text.AlignHCenter
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: 320
                wrapMode: Text.WordWrap
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Qt.rgba(win.effectiveForeground.r, win.effectiveForeground.g, win.effectiveForeground.b, 0.12)
            }

            RowLayout {
                spacing: 10
                Layout.alignment: Qt.AlignHCenter

                Label {
                    text: qsTr("Source:")
                    color: win.effectiveForeground
                    opacity: 0.6
                    font.pixelSize: 12
                }
                Label {
                    text: '<a href="https://github.com/pmunos3/scratch" style="color:' + theme.accent + '">github.com/pmunos3/scratch</a>'
                    textFormat: Text.RichText
                    onLinkActivated: (link) => Qt.openUrlExternally(link)
                    font.pixelSize: 12
                }
            }

            Label {
                text: qsTr("MIT License · © omega23gamma")
                color: win.effectiveForeground
                opacity: 0.5
                font.pixelSize: 11
                Layout.alignment: Qt.AlignHCenter
            }

            Button {
                text: qsTr("Close")
                flat: true
                focusPolicy: Qt.NoFocus
                Layout.alignment: Qt.AlignHCenter
                onClicked: aboutDialog.close()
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
