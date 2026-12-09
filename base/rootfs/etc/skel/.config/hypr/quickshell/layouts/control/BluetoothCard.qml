import QtQuick
import QtQuick.Layouts

Rectangle {
    id: btCard
    required property var palette
    required property var ctrl

    readonly property color cBg: (palette && palette.bg) ? palette.bg : "#181825"
    readonly property color cSurface: (palette && palette.surface) ? palette.surface : "#1e1e2e"
    readonly property color cChip: (palette && palette.chip) ? palette.chip : "#313244"
    readonly property color cText: (palette && palette.text) ? palette.text : "#cdd6f4"
    readonly property color cMuted: (palette && palette.muted) ? palette.muted : "#a6adc8"
    readonly property color cAccent: (palette && palette.accent) ? palette.accent : "#89b4fa"
    readonly property color cAccentText: (palette && palette.accentText) ? palette.accentText : "#11111b"

    Layout.fillWidth: true
    implicitHeight: 54
    radius: 9
    color: cBg
    border.width: 1
    border.color: cChip

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 8

        Rectangle {
            width: 30
            height: 30
            radius: 7
            color: ctrl.btPowered ? cAccent : cSurface

            Text {
                anchors.centerIn: parent
                text: "BT"
                color: ctrl.btPowered ? cAccentText : cMuted
                font.pixelSize: 10
                font.bold: true
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: ctrl.togglePower()
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: "Bluetooth"
                color: cText
                font.pixelSize: 12
                font.bold: true
            }

            Text {
                Layout.fillWidth: true
                text: ctrl.btPowered ? "Activé" : "Désactivé"
                color: cMuted
                font.pixelSize: 10
            }
        }
    }
}
