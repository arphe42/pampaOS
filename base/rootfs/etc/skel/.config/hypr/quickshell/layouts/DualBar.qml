import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import ".."

Scope {
    id: layoutRoot
    required property var palette

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; left: true; right: true }
            implicitHeight: 34
            color: layoutRoot.palette.bg
            exclusionMode: ExclusionMode.Auto

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 10

                Text {
                    color: layoutRoot.palette.text
                    font.pixelSize: 13
                    text: Qt.formatDateTime(ThemeState.nowDate, "dddd d MMMM yyyy — HH:mm")
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    width: 125
                    height: 24
                    radius: 6
                    color: layoutRoot.palette.chip

                    Text {
                        anchors.centerIn: parent
                        color: layoutRoot.palette.accent
                        font.pixelSize: 12
                        font.bold: true
                        text: "Thème: " + ThemeState.currentTheme
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ThemeState.cycleTheme()
                    }
                }

                Rectangle {
                    width: 135
                    height: 24
                    radius: 6
                    color: layoutRoot.palette.chip

                    Text {
                        anchors.centerIn: parent
                        color: layoutRoot.palette.text
                        font.pixelSize: 12
                        font.bold: true
                        text: "Layout: " + ThemeState.currentLayout
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ThemeState.cycleLayout()
                    }
                }
            }
        }

        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { bottom: true; left: true; right: true }
            implicitHeight: 24
            color: layoutRoot.palette.surface
            exclusionMode: ExclusionMode.Auto

            Text {
                anchors.centerIn: parent
                color: layoutRoot.palette.muted
                font.pixelSize: 11
                text: "Barre inférieure (" + ThemeState.currentLayout + " • " + ThemeState.currentTheme + ")"
            }
        }
    }
}
