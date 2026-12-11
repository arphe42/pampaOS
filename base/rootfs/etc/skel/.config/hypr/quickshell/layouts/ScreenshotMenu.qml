import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

Scope {
    id: shotRoot
    required property var palette

    property bool visibleMenu: false
    property string imagePath: ""
    property string resultPath: "/tmp/qs-screenshot-choice"

    readonly property color cBg: (palette && palette.bg) ? palette.bg : "#181825"
    readonly property color cSurface: (palette && palette.surface) ? palette.surface : "#1e1e2e"
    readonly property color cChip: (palette && palette.chip) ? palette.chip : "#313244"
    readonly property color cText: (palette && palette.text) ? palette.text : "#cdd6f4"
    readonly property color cMuted: (palette && palette.muted) ? palette.muted : "#a6adc8"
    readonly property color cAccent: (palette && palette.accent) ? palette.accent : "#89b4fa"

    Process {
        id: writeChoiceProc
    }

    function open(path) {
        shotRoot.imagePath = path
        shotRoot.visibleMenu = true
    }

    function close() {
        shotRoot.writeChoice("copy")
    }

    function writeChoice(choice) {
        visibleMenu = false
        writeChoiceProc.command = [
            "python3",
            "-c",
            "import sys; open(sys.argv[1], 'w').write(sys.argv[2] + '\\n')",
            shotRoot.resultPath,
            choice
        ]
        writeChoiceProc.running = true
    }

    PanelWindow {
        id: shotWin
        visible: shotRoot.visibleMenu
        anchors.top: true
        anchors.right: true
        margins.top: 44
        margins.right: 16
        implicitWidth: 320
        implicitHeight: 245
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: shotRoot.cBg
            border.width: 1
            border.color: shotRoot.cChip

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                Text {
                    text: "Capture d'écran"
                    color: shotRoot.cText
                    font.pixelSize: 14
                    font.bold: true
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 8
                    color: shotRoot.cSurface
                    border.width: 1
                    border.color: shotRoot.cChip
                    clip: true

                    Image {
                        anchors.fill: parent
                        anchors.margins: 4
                        fillMode: Image.PreserveAspectFit
                        cache: false
                        source: shotRoot.imagePath.length > 0 ? ("file://" + shotRoot.imagePath) : ""
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: 8
                        color: copyArea.containsMouse ? shotRoot.cChip : shotRoot.cSurface
                        border.width: 1
                        border.color: shotRoot.cChip

                        Text {
                            anchors.centerIn: parent
                            text: "Copier uniquement"
                            color: shotRoot.cText
                            font.pixelSize: 12
                        }

                        MouseArea {
                            id: copyArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: shotRoot.writeChoice("copy")
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: 8
                        color: saveArea.containsMouse ? shotRoot.cAccent : shotRoot.cSurface
                        border.width: 1
                        border.color: shotRoot.cAccent

                        Text {
                            anchors.centerIn: parent
                            text: "Enregistrer"
                            color: saveArea.containsMouse ? shotRoot.cBg : shotRoot.cText
                            font.pixelSize: 12
                            font.bold: true
                        }

                        MouseArea {
                            id: saveArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: shotRoot.writeChoice("save")
                        }
                    }
                }
            }
        }
    }
}

