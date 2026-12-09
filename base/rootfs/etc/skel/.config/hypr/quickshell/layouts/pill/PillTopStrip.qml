import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import QtQuick

Item {
    id: topStrip
    required property var palette
    required property var barWindow
    required property var themeState
    readonly property int clockWidth: clockPill.width
    implicitHeight: 36

    Row {
        id: wsRow
        visible: barWindow.isExpanded && !barWindow.isOverlayMode
        anchors {
            left: parent.left
            leftMargin: 12
            verticalCenter: parent.verticalCenter
        }
        spacing: 4

        Repeater {
            model: 10

            Rectangle {
                required property int index
                readonly property int wsId: index + 1
                readonly property var wsObj: {
                    for (let i = 0; i < Hyprland.workspaces.values.length; i++) {
                        const w = Hyprland.workspaces.values[i]
                        if (w.id === wsId) return w
                    }
                    return null
                }
                readonly property bool isFocused: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === wsId
                readonly property bool hasWindows: wsObj !== null && wsObj.lastIpcObject && wsObj.lastIpcObject.windows > 0

                width: isFocused ? 14 : 7
                height: 7
                radius: 4
                color: isFocused
                    ? topStrip.palette.accent
                    : (hasWindows ? topStrip.palette.text : topStrip.palette.muted)
                opacity: isFocused ? 1.0 : (hasWindows ? 0.85 : 0.35)

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch("workspace " + wsId)
                }
            }
        }
    }

    Rectangle {
        id: clockPill
        anchors.centerIn: parent
        width: clockLabel.implicitWidth + 18
        height: 24
        radius: 8
        color: (topStrip.themeState && topStrip.themeState.calOpen) ? topStrip.palette.chip : "transparent"

        Text {
            id: clockLabel
            anchors.centerIn: parent
            font.pixelSize: 13
            color: topStrip.palette.text
            text: topStrip.themeState ? Qt.formatDateTime(topStrip.themeState.nowDate, "ddd d MMM — HH:mm") : ""
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (!topStrip.themeState) return
                topStrip.themeState.calOpen = !topStrip.themeState.calOpen
                if (topStrip.themeState.calOpen) {
                    topStrip.themeState.ctrlOpen = false
                    topStrip.themeState.menuOpen = false
                    topStrip.themeState.launcherOpen = false
                    topStrip.themeState.themePickerOpen = false
                }
            }
        }
    }

    Row {
        id: trayRow
        anchors {
            right: parent.right
            rightMargin: 12
            verticalCenter: parent.verticalCenter
        }
        spacing: 6
        visible: barWindow.isExpanded

        Repeater {
            model: SystemTray.items

            Rectangle {
                id: trayItem
                required property var modelData

                readonly property string rawIcon: modelData.icon || ""
                readonly property string resolvedIcon: {
                    if (rawIcon === "") return ""
                    if (rawIcon.startsWith("image://") || rawIcon.startsWith("file://") || rawIcon.startsWith("/")) {
                        return rawIcon
                    }
                    return Quickshell.iconPath(rawIcon, true)
                }

                width: 22
                height: 22
                radius: 6
                color: trayMouse.containsMouse ? topStrip.palette.chip : "transparent"

                QsMenuAnchor {
                    id: trayMenuAnchor
                    menu: trayItem.modelData ? trayItem.modelData.menu : null
                    anchor.window: topStrip.barWindow
                    anchor.item: trayItem
                    anchor.edges: Edges.Bottom
                    anchor.gravity: Edges.Bottom
                }

                Image {
                    id: trayImg
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    source: trayItem.resolvedIcon
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    cache: false
                    visible: trayItem.resolvedIcon !== "" && status === Image.Ready && implicitWidth > 0 && implicitHeight > 0
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    radius: 4
                    color: topStrip.palette.chip
                    visible: !trayImg.visible

                    Text {
                        anchors.centerIn: parent
                        text: (trayItem.modelData.title || trayItem.modelData.id || "•").charAt(0).toUpperCase()
                        color: topStrip.palette.text
                        font.pixelSize: 10
                        font.bold: true
                    }
                }

                MouseArea {
                    id: trayMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function(mouse) {
                        const item = trayItem.modelData
                        if (!item) return

                        if (mouse.button === Qt.RightButton || item.onlyMenu) {
                            if (item.menu) {
                                trayMenuAnchor.open()
                            } else if (typeof item.display === "function") {
                                const pt = topStrip.barWindow.mapFromItem(trayItem, 0, trayItem.height)
                                item.display(topStrip.barWindow, Math.round(pt.x), Math.round(pt.y))
                            } else if (typeof item.secondaryActivate === "function") {
                                item.secondaryActivate()
                            }
                            return
                        }

                        if (typeof item.activate === "function") {
                            item.activate()
                        } else if (item.menu) {
                            trayMenuAnchor.open()
                        }
                    }
                }
            }
        }
    }
}
