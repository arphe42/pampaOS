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

                Rectangle {
                    Layout.preferredWidth: clockLabel.implicitWidth + 14
                    Layout.preferredHeight: 24
                    radius: 6
                    color: ThemeState.calOpen ? layoutRoot.palette.chip : "transparent"

                    Text {
                        id: clockLabel
                        anchors.centerIn: parent
                        color: layoutRoot.palette.text
                        font.pixelSize: 13
                        text: Qt.formatDateTime(ThemeState.nowDate, "dddd d MMMM yyyy — HH:mm")
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ThemeState.calOpen = !ThemeState.calOpen
                    }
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
    }
}
