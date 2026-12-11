import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: notifBody
    required property var palette
    required property var themeState
    spacing: 8

    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Text {
            text: "NOTIFICATIONS (" + (notifBody.themeState && notifBody.themeState.notifHistory ? notifBody.themeState.notifHistory.length : 0) + ")"
            color: notifBody.palette.muted
            font.pixelSize: 11
            font.bold: true
            Layout.fillWidth: true
        }

        Rectangle {
            visible: notifBody.themeState && notifBody.themeState.notifHistory && notifBody.themeState.notifHistory.length > 0
            height: 22
            implicitWidth: clearText.implicitWidth + 12
            radius: 6
            color: clearMouse.containsMouse ? notifBody.palette.chip : "transparent"

            Text {
                id: clearText
                anchors.centerIn: parent
                text: "Effacer"
                color: notifBody.palette.muted
                font.pixelSize: 11
                font.bold: true
            }

            MouseArea {
                id: clearMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (notifBody.themeState) notifBody.themeState.clearNotifs()
                }
            }
        }

        Rectangle {
            width: 22
            height: 22
            radius: 6
            color: closeNotifMouse.containsMouse ? notifBody.palette.chip : "transparent"

            Text {
                anchors.centerIn: parent
                text: "✕"
                color: notifBody.palette.text
                font.pixelSize: 12
            }

            MouseArea {
                id: closeNotifMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (notifBody.themeState) notifBody.themeState.notifOpen = false
                }
            }
        }
    }

    Text {
        visible: !notifBody.themeState || !notifBody.themeState.notifHistory || notifBody.themeState.notifHistory.length === 0
        text: "Aucune notification"
        color: notifBody.palette.muted
        font.pixelSize: 12
        Layout.alignment: Qt.AlignHCenter
        Layout.fillHeight: true
    }

    ListView {
        id: notifList
        visible: notifBody.themeState && notifBody.themeState.notifHistory && notifBody.themeState.notifHistory.length > 0
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 6
        model: notifBody.themeState ? notifBody.themeState.notifHistory : []

        delegate: Rectangle {
            required property var modelData
            width: notifList.width
            implicitHeight: notifItemCol.implicitHeight + 14
            radius: 8
            color: notifBody.palette.bg
            border.width: 1
            border.color: notifBody.palette.chip

            ColumnLayout {
                id: notifItemCol
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 8
                }
                spacing: 3

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: modelData.appName || "Système"
                        color: notifBody.palette.accent
                        font.pixelSize: 11
                        font.bold: true
                        Layout.fillWidth: true
                    }
                    Text {
                        text: "✕"
                        color: notifBody.palette.muted
                        font.pixelSize: 11
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (notifBody.themeState) notifBody.themeState.removeNotif(modelData.id)
                            }
                        }
                    }
                }

                Text {
                    visible: (modelData.summary || "").length > 0
                    text: modelData.summary || ""
                    color: notifBody.palette.text
                    font.pixelSize: 12
                    font.bold: true
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }

                Text {
                    visible: (modelData.body || "").length > 0
                    text: modelData.body || ""
                    color: notifBody.palette.muted
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }
    }
}

