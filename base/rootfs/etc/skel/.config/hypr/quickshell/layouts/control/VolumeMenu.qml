import QtQuick
import QtQuick.Layouts

Rectangle {
    id: volMenu
    required property var palette
    required property var ctrl

    readonly property color cBg: (palette && palette.bg) ? palette.bg : "#181825"
    readonly property color cSurface: (palette && palette.surface) ? palette.surface : "#1e1e2e"
    readonly property color cChip: (palette && palette.chip) ? palette.chip : "#313244"
    readonly property color cText: (palette && palette.text) ? palette.text : "#cdd6f4"
    readonly property color cMuted: (palette && palette.muted) ? palette.muted : "#a6adc8"
    readonly property color cAccent: (palette && palette.accent) ? palette.accent : "#89b4fa"
    readonly property color cAccentText: (palette && palette.accentText) ? palette.accentText : "#11111b"

    visible: ctrl.volMenuOpen
    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + 16
    radius: 9
    color: cBg
    border.width: 1
    border.color: cChip

    ColumnLayout {
        id: col
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 8
        }
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: volMenu.ctrl.volMuted
                    ? ("Son principal : Muet (" + volMenu.ctrl.volPercent + "%)")
                    : ("Son principal : " + volMenu.ctrl.volPercent + "%")
                color: cText
                font.pixelSize: 12
                font.bold: true
                Layout.fillWidth: true
            }
            Rectangle {
                width: 68
                height: 22
                radius: 6
                color: cChip

                Text {
                    anchors.centerIn: parent
                    text: volMenu.ctrl.volMuted ? "Réactiver" : "Muet"
                    color: cText
                    font.pixelSize: 11
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: volMenu.ctrl.toggleMasterMute()
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                width: 26
                height: 24
                radius: 6
                color: cChip

                Text {
                    anchors.centerIn: parent
                    text: "-"
                    color: cText
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: volMenu.ctrl.setMasterVolume(volMenu.ctrl.volPercent - 5)
                }
            }

            Item {
                Layout.fillWidth: true
                height: 14

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 6
                    radius: 3
                    color: cSurface

                    Rectangle {
                        width: parent.width * (Math.min(100, Math.max(0, volMenu.ctrl.volPercent)) / 100.0)
                        height: parent.height
                        radius: 3
                        color: volMenu.ctrl.volMuted ? cMuted : cAccent
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onWheel: function(wheel) {
                        const step = wheel.angleDelta.y > 0 ? 2 : -2
                        volMenu.ctrl.setMasterVolume(volMenu.ctrl.volPercent + step)
                    }
                    onPressed: function(mouse) {
                        volMenu.ctrl.setMasterVolume((mouse.x / Math.max(1, width)) * 100)
                    }
                    onPositionChanged: function(mouse) {
                        if (pressed) {
                            volMenu.ctrl.setMasterVolume((mouse.x / Math.max(1, width)) * 100)
                        }
                    }
                }
            }

            Rectangle {
                width: 26
                height: 24
                radius: 6
                color: cChip

                Text {
                    anchors.centerIn: parent
                    text: "+"
                    color: cText
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: volMenu.ctrl.setMasterVolume(volMenu.ctrl.volPercent + 5)
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: cChip
        }

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Périphériques de sortie (" + ctrl.sinksModel.count + ")"
                color: cMuted
                font.pixelSize: 11
                font.bold: true
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                width: 64
                height: 20
                radius: 5
                color: cChip

                Text {
                    anchors.centerIn: parent
                    text: "Actualiser"
                    color: cText
                    font.pixelSize: 10
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ctrl.refreshAudio()
                }
            }
        }

        ColumnLayout {
            visible: ctrl.sinksModel.count > 0
            Layout.fillWidth: true
            spacing: 4

            Repeater {
                model: ctrl.sinksModel

                Rectangle {
                    required property int sinkId
                    required property string name
                    required property bool active
                    readonly property int targetSinkId: sinkId

                    Layout.fillWidth: true
                    height: 30
                    radius: 6
                    color: active ? cChip : cSurface

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 6

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: name
                            color: active ? cAccent : cText
                            font.pixelSize: 12
                            font.bold: active
                        }

                        Text {
                            text: active ? "Actif" : "Choisir"
                            color: active ? cAccent : cMuted
                            font.pixelSize: 10
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ctrl.selectSink(targetSinkId)
                    }
                }
            }
        }

        Text {
            visible: ctrl.sinksModel.count === 0
            text: "Aucun périphérique de sortie détecté"
            color: cMuted
            font.pixelSize: 11
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: cChip
        }

        Text {
            text: "Applications (" + ctrl.appsModel.count + ")"
            color: cMuted
            font.pixelSize: 11
            font.bold: true
        }

        ColumnLayout {
            visible: ctrl.appsModel.count > 0
            Layout.fillWidth: true
            spacing: 4

            Repeater {
                model: ctrl.appsModel

                Rectangle {
                    required property string streamIds
                    required property string name
                    required property int volume
                    required property bool muted
                    readonly property string targetIds: streamIds

                    Layout.fillWidth: true
                    height: 44
                    radius: 6
                    color: cSurface

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        anchors.topMargin: 5
                        anchors.bottomMargin: 5
                        spacing: 3

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: name
                                color: cText
                                font.pixelSize: 11
                                font.bold: true
                            }

                            Text {
                                text: muted ? "Muet" : (volume + "%")
                                color: cMuted
                                font.pixelSize: 10
                            }

                            Rectangle {
                                width: 40
                                height: 18
                                radius: 4
                                color: muted ? cAccent : cBg

                                Text {
                                    anchors.centerIn: parent
                                    text: "Muet"
                                    color: muted ? cAccentText : cMuted
                                    font.pixelSize: 9
                                    font.bold: muted
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ctrl.toggleAppMute(targetIds)
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            height: 14

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 5
                                radius: 2.5
                                color: cBg

                                Rectangle {
                                    width: parent.width * (Math.min(100, volume) / 100.0)
                                    height: parent.height
                                    radius: 2.5
                                    color: muted ? cMuted : cAccent
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onWheel: function(wheel) {
                                    const step = wheel.angleDelta.y > 0 ? 2 : -2
                                    ctrl.setAppVolume(targetIds, volume + step)
                                }
                                onPressed: function(mouse) {
                                    ctrl.setAppVolume(targetIds, (mouse.x / width) * 100)
                                }
                                onPositionChanged: function(mouse) {
                                    if (pressed) {
                                        ctrl.setAppVolume(targetIds, (mouse.x / width) * 100)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Text {
            visible: ctrl.appsModel.count === 0
            text: "Aucune application en cours de lecture"
            color: cMuted
            font.pixelSize: 11
        }
    }
}
