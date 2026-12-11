import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts

Scope {
    id: notifRoot
    required property var palette

    property var notifObjects: ({})

    NotificationServer {
        id: server
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: function(notif) {
            notif.tracked = true
            notifRoot.notifObjects[notif.id] = notif

            const entry = {
                id: notif.id,
                appName: notif.appName || "Système",
                summary: notif.summary || "",
                body: notif.body || ""
            }

            ThemeState.notifHistory = [entry].concat(ThemeState.notifHistory).slice(0, 30)
            ThemeState.notifPopups = [entry].concat(ThemeState.notifPopups).slice(0, 4)

            notif.closed.connect(function() {
                ThemeState.dismissNotifPopup(notif.id)
                delete notifRoot.notifObjects[notif.id]
            })
        }
    }

    Connections {
        target: ThemeState
        function onNotifDismissed(id) {
            const obj = notifRoot.notifObjects[id]
            if (obj) {
                obj.dismiss()
                delete notifRoot.notifObjects[id]
            }
        }
        function onNotifCleared() {
            for (const key in notifRoot.notifObjects) {
                if (notifRoot.notifObjects[key]) {
                    notifRoot.notifObjects[key].dismiss()
                }
            }
            notifRoot.notifObjects = ({})
        }
    }

    // Popups centrés en haut sous la pilule
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: popupWin
            required property var modelData
            screen: modelData
            visible: ThemeState.notifPopups.length > 0 && !ThemeState.notifOpen

            anchors {
                top: true
            }
            margins {
                top: 48
            }

            implicitWidth: 388
            implicitHeight: Math.max(1, popupCol.implicitHeight + 8)
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay

            ColumnLayout {
                id: popupCol
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                }
                spacing: 8

                Repeater {
                    model: ThemeState.notifPopups

                    Rectangle {
                        id: toastCard
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: toastContent.implicitHeight + 20
                        radius: 12
                        color: notifRoot.palette.surface
                        border.width: 1
                        border.color: notifRoot.palette.accent

                        Timer {
                            interval: 5000
                            running: true
                            repeat: false
                            onTriggered: ThemeState.dismissNotifPopup(toastCard.modelData.id)
                        }

                        ColumnLayout {
                            id: toastContent
                            anchors {
                                left: parent.left
                                right: parent.right
                                top: parent.top
                                margins: 10
                            }
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: toastCard.modelData.appName || "Système"
                                    color: notifRoot.palette.accent
                                    font.pixelSize: 11
                                    font.bold: true
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: "✕"
                                    color: notifRoot.palette.muted
                                    font.pixelSize: 12
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ThemeState.dismissNotifPopup(toastCard.modelData.id)
                                    }
                                }
                            }

                            Text {
                                visible: (toastCard.modelData.summary || "").length > 0
                                text: toastCard.modelData.summary || ""
                                color: notifRoot.palette.text
                                font.pixelSize: 13
                                font.bold: true
                                wrapMode: Text.Wrap
                                Layout.fillWidth: true
                            }

                            Text {
                                visible: (toastCard.modelData.body || "").length > 0
                                text: toastCard.modelData.body || ""
                                color: notifRoot.palette.muted
                                font.pixelSize: 12
                                wrapMode: Text.Wrap
                                maximumLineCount: 3
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
            }
        }
    }
}

