import QtQuick
import QtQuick.Layouts

Rectangle {
    id: btMenu
    required property var palette
    required property var ctrl

    readonly property color cBg: (palette && palette.bg) ? palette.bg : "#181825"
    readonly property color cSurface: (palette && palette.surface) ? palette.surface : "#1e1e2e"
    readonly property color cChip: (palette && palette.chip) ? palette.chip : "#313244"
    readonly property color cText: (palette && palette.text) ? palette.text : "#cdd6f4"
    readonly property color cMuted: (palette && palette.muted) ? palette.muted : "#a6adc8"
    readonly property color cAccent: (palette && palette.accent) ? palette.accent : "#89b4fa"
    readonly property color cAccentText: (palette && palette.accentText) ? palette.accentText : "#11111b"

    visible: ctrl.btMenuOpen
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

        // Ligne d'état et d'actions compacte, alignée au style du menu
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Rectangle {
                width: 22
                height: 22
                radius: 5
                color: ctrl.btPowered ? cAccent : cChip

                Text {
                    anchors.centerIn: parent
                    text: "BT"
                    color: ctrl.btPowered ? cAccentText : cMuted
                    font.pixelSize: 9
                    font.bold: true
                }
            }

            Text {
                text: ctrl.btPowered ? "Bluetooth actif" : "Bluetooth inactif"
                color: ctrl.btPowered ? cText : cMuted
                font.pixelSize: 11
                font.bold: true
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                width: 54
                height: 22
                radius: 5
                color: ctrl.btPowered ? cChip : cAccent

                Text {
                    anchors.centerIn: parent
                    text: ctrl.btPowered ? "Off" : "On"
                    color: ctrl.btPowered ? cText : cAccentText
                    font.pixelSize: 10
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ctrl.togglePower()
                }
            }

            Rectangle {
                width: 60
                height: 22
                radius: 5
                color: ctrl.btScanning ? cAccent : cChip

                Text {
                    anchors.centerIn: parent
                    text: ctrl.btScanning ? "Stop" : "Scanner"
                    color: ctrl.btScanning ? cAccentText : cAccent
                    font.pixelSize: 10
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ctrl.toggleScan()
                }
            }

            Rectangle {
                width: 62
                height: 22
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
                    onClicked: ctrl.refreshBluetooth()
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: cChip
        }

        Text {
            text: "Mes appareils (" + ctrl.knownModel.count + ")"
            color: cMuted
            font.pixelSize: 11
            font.bold: true
        }

        Repeater {
            model: ctrl.knownModel

            Rectangle {
                required property string mac
                required property string name
                required property bool connected

                Layout.fillWidth: true
                height: 32
                radius: 6
                color: connected ? cChip : cSurface

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 6
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: name
                        color: connected ? cAccent : cText
                        font.pixelSize: 12
                        font.bold: connected
                    }

                    Rectangle {
                        width: 66
                        height: 22
                        radius: 5
                        color: cBg

                        Text {
                            anchors.centerIn: parent
                            text: connected ? "Déco" : "Connecter"
                            color: connected ? cAccent : cText
                            font.pixelSize: 10
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ctrl.toggleDevice(mac, connected)
                        }
                    }

                    Rectangle {
                        width: 54
                        height: 22
                        radius: 5
                        color: cBg

                        Text {
                            anchors.centerIn: parent
                            text: "Oublier"
                            color: cMuted
                            font.pixelSize: 10
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ctrl.forgetDevice(mac)
                        }
                    }
                }
            }
        }

        Text {
            visible: ctrl.knownModel.count === 0
            text: "Aucun appareil enregistré"
            color: cMuted
            font.pixelSize: 11
        }

        Rectangle {
            visible: ctrl.discoveredModel.count > 0
            Layout.fillWidth: true
            height: 1
            color: cChip
        }

        Text {
            visible: ctrl.discoveredModel.count > 0
            text: "Appareils découverts (" + ctrl.discoveredModel.count + ")"
            color: cMuted
            font.pixelSize: 11
            font.bold: true
        }

        ListView {
            id: discoveredList
            visible: ctrl.discoveredModel.count > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(ctrl.discoveredModel.count, 5) * 36 - 4
            clip: true
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            model: ctrl.discoveredModel

            delegate: Rectangle {
                required property string mac
                required property string name

                width: discoveredList.width
                height: 32
                radius: 6
                color: cSurface

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 6
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: name
                        color: cText
                        font.pixelSize: 12
                    }

                    Rectangle {
                        width: 58
                        height: 22
                        radius: 5
                        color: cAccent

                        Text {
                            anchors.centerIn: parent
                            text: "Pairer"
                            color: cAccentText
                            font.pixelSize: 10
                            font.bold: true
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ctrl.pairAndTrustDevice(mac)
                        }
                    }

                    Rectangle {
                        width: 54
                        height: 22
                        radius: 5
                        color: cBg

                        Text {
                            anchors.centerIn: parent
                            text: "Oublier"
                            color: cMuted
                            font.pixelSize: 10
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ctrl.forgetDevice(mac)
                        }
                    }
                }
            }
        }
    }
}

