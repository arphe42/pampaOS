import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import ".."

Scope {
    id: menuRoot
    required property var palette

    readonly property var themes: ["catppuccin", "nord"]
    readonly property var layouts: ["topbar", "dualbar", "ultrawide"]

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: ThemeState.menuOpen

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            color: "#80000000"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            MouseArea {
                anchors.fill: parent
                onClicked: ThemeState.menuOpen = false
            }

            Rectangle {
                id: card
                anchors.centerIn: parent
                width: 360
                implicitHeight: contentCol.implicitHeight + 36
                radius: 14
                color: menuRoot.palette.surface
                border.width: 1
                border.color: menuRoot.palette.chip
                focus: true

                Keys.onEscapePressed: ThemeState.menuOpen = false

                MouseArea {
                    anchors.fill: parent
                    onClicked: function(mouse) { mouse.accepted = true }
                }

                ColumnLayout {
                    id: contentCol
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        margins: 18
                    }
                    spacing: 14

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: "Thème & Disposition"
                            color: menuRoot.palette.text
                            font.pixelSize: 16
                            font.bold: true
                        }

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            width: 28
                            height: 28
                            radius: 7
                            color: menuRoot.palette.bg

                            Text {
                                anchors.centerIn: parent
                                text: "✕"
                                color: menuRoot.palette.muted
                                font.pixelSize: 13
                                font.bold: true
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ThemeState.menuOpen = false
                            }
                        }
                    }

                    Text {
                        text: "PALETTE DE COULEURS"
                        color: menuRoot.palette.muted
                        font.pixelSize: 11
                        font.bold: true
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Repeater {
                            model: menuRoot.themes

                            Rectangle {
                                required property string modelData
                                readonly property bool active: ThemeState.currentTheme === modelData

                                Layout.fillWidth: true
                                height: 36
                                radius: 8
                                color: active ? menuRoot.palette.accent : menuRoot.palette.bg
                                border.width: 1
                                border.color: active ? menuRoot.palette.accent : menuRoot.palette.chip

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData
                                    color: active ? menuRoot.palette.accentText : menuRoot.palette.text
                                    font.pixelSize: 13
                                    font.bold: active
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ThemeState.setTheme(parent.modelData)
                                }
                            }
                        }
                    }

                    Text {
                        text: "DISPOSITION DES BARRES"
                        color: menuRoot.palette.muted
                        font.pixelSize: 11
                        font.bold: true
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Repeater {
                            model: menuRoot.layouts

                            Rectangle {
                                required property string modelData
                                readonly property bool active: ThemeState.currentLayout === modelData

                                Layout.fillWidth: true
                                height: 36
                                radius: 8
                                color: active ? menuRoot.palette.accent : menuRoot.palette.bg
                                border.width: 1
                                border.color: active ? menuRoot.palette.accent : menuRoot.palette.chip

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData
                                    color: active ? menuRoot.palette.accentText : menuRoot.palette.text
                                    font.pixelSize: 13
                                    font.bold: active
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ThemeState.setLayout(parent.modelData)
                                }
                            }
                        }
                    }
                }
            }

            onVisibleChanged: {
                if (visible) {
                    card.forceActiveFocus()
                }
            }
        }
    }
}
