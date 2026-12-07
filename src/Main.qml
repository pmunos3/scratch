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

    // Scratch is a typing app: a text field keeps focus most of the time, so
    // no single key is a shortcut. Help moves to F1, quit and close to Ctrl.
    // Two Shortcuts, not a `sequences` array, so the offscreen look tool can
    // open the help popup through `--keys F1`.
    Shortcut { sequence: "F1"; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "Ctrl+?"; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "Ctrl+Q"; onActivated: Qt.quit() }
    Shortcut { sequence: "Ctrl+W"; onActivated: Qt.quit() }
    Shortcut { sequence: "Ctrl+K"; onActivated: backend.clear() }
    Shortcut { sequence: "Ctrl+D"; onActivated: pad.insertTimestamp() }

    Item {
        anchors.fill: parent
        LayoutMirroring.enabled: win.rightToLeft
        LayoutMirroring.childrenInherit: true

        // A dim hint in the bottom corner so the shortcuts key is one glance
        // away. Sits outside the ScrollView so the text never writes over it.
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
                wrapMode: TextEdit.Wrap
                selectByMouse: true
                focus: true
                placeholderText: qsTr("Start typing. Everything is saved.")
                font.pixelSize: 16
                color: theme.foreground

                // A two-way bind would fight itself: write the backend out
                // once, then sync each side on the other's change.
                Component.onCompleted: text = backend.text
                Connections {
                    target: backend
                    function onTextChanged() {
                        if (pad.text !== backend.text)
                            pad.text = backend.text
                    }
                }
                onTextChanged: if (text !== backend.text) backend.text = text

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
            // A popup is not an Item and doesn't inherit the window's
            // mirroring, so its content opts in.
            LayoutMirroring.enabled: win.rightToLeft
            LayoutMirroring.childrenInherit: true

            Repeater {
                model: [
                    { keys: "Ctrl+K", action: qsTr("Clear the pad") },
                    { keys: "Ctrl+D", action: qsTr("Insert the current date and time") },
                    { keys: "F1", action: qsTr("Show or hide the shortcuts") },
                    { keys: "Ctrl+Q", action: qsTr("Quit") }
                ]
                delegate: RowLayout {
                    required property var modelData
                    spacing: 24

                    Label {
                        Layout.preferredWidth: 110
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
