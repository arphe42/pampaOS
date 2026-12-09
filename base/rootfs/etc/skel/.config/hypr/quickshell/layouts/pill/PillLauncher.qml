import Quickshell
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: launcherBody
    required property var palette
    required property bool isLauncher
    required property var themeState
    spacing: 10

    property int selectedIndex: 0

    readonly property var filteredApps: {
        const query = searchInput.text.trim().toLowerCase()
        const all = DesktopEntries.applications ? DesktopEntries.applications.values : []
        const out = []
        for (let i = 0; i < all.length; i++) {
            const entry = all[i]
            if (!entry || entry.noDisplay) continue
            const name = (entry.name || "").toLowerCase()
            const execStr = (entry.execString || "").toLowerCase()
            if (query === "" || name.indexOf(query) !== -1 || execStr.indexOf(query) !== -1) {
                out.push(entry)
                if (out.length >= 80) break
            }
        }
        out.sort(function(a, b) {
            return (a.name || "").localeCompare(b.name || "", undefined, { sensitivity: "base" })
        })
        return out
    }

    onFilteredAppsChanged: {
        selectedIndex = 0
    }

    function moveSelection(delta) {
        const count = filteredApps.length
        if (count <= 0) {
            selectedIndex = 0
            return
        }
        let next = selectedIndex + delta
        if (next < 0) next = 0
        if (next >= count) next = count - 1
        selectedIndex = next
        appGrid.positionViewAtIndex(selectedIndex, GridView.Contain)
    }

    function launchEntry(entry) {
        if (!entry || !entry.execString) return
        const cmd = entry.execString.replace(/\s+%[fFuUdDnNickvm]/g, "").trim()
        if (cmd === "") return
        const wrapped = 'if uwsm check is-active >/dev/null 2>&1; then exec uwsm app -- ' + cmd + '; else exec ' + cmd + '; fi'
        Quickshell.execDetached(["sh", "-c", wrapped])
        searchInput.text = ""
        launcherBody.selectedIndex = 0
        if (launcherBody.themeState) launcherBody.themeState.launcherOpen = false
    }

    onVisibleChanged: {
        if (visible) {
            searchInput.text = ""
            launcherBody.selectedIndex = 0
            searchInput.forceActiveFocus()
        }
    }

    Rectangle {
        Layout.fillWidth: true
        height: 32
        radius: 8
        color: launcherBody.palette.chip
        border.width: 1
        border.color: searchInput.activeFocus ? launcherBody.palette.accent : "transparent"

        TextInput {
            id: searchInput
            anchors {
                fill: parent
                leftMargin: 10
                rightMargin: 10
            }
            verticalAlignment: TextInput.AlignVCenter
            color: launcherBody.palette.text
            font.pixelSize: 13
            clip: true
            focus: launcherBody.isLauncher

            Keys.onEscapePressed: {
                if (launcherBody.themeState) launcherBody.themeState.launcherOpen = false
            }
            Keys.onLeftPressed: function(event) {
                launcherBody.moveSelection(-1)
                event.accepted = true
            }
            Keys.onRightPressed: function(event) {
                launcherBody.moveSelection(1)
                event.accepted = true
            }
            Keys.onUpPressed: function(event) {
                launcherBody.moveSelection(-appGrid.columns)
                event.accepted = true
            }
            Keys.onDownPressed: function(event) {
                launcherBody.moveSelection(appGrid.columns)
                event.accepted = true
            }
            Keys.onReturnPressed: {
                if (launcherBody.filteredApps.length > 0) {
                    const idx = Math.max(0, Math.min(launcherBody.selectedIndex, launcherBody.filteredApps.length - 1))
                    launcherBody.launchEntry(launcherBody.filteredApps[idx])
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Rechercher..."
                color: launcherBody.palette.muted
                font.pixelSize: 13
                visible: searchInput.text.length === 0
            }
        }
    }

    GridView {
        id: appGrid
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        readonly property int columns: 5
        cellWidth: Math.floor(width / columns)
        cellHeight: 74
        model: launcherBody.filteredApps

        delegate: Item {
            id: gridCell
            required property var modelData
            required property int index
            readonly property bool isSelected: index === launcherBody.selectedIndex
            width: appGrid.cellWidth
            height: appGrid.cellHeight

            readonly property string rawIcon: modelData.icon || ""
            readonly property string resolvedIcon: {
                if (rawIcon === "") return ""
                if (rawIcon.startsWith("image://") || rawIcon.startsWith("file://") || rawIcon.startsWith("/")) {
                    return rawIcon
                }
                return Quickshell.iconPath(rawIcon, true)
            }

            Rectangle {
                anchors {
                    fill: parent
                    margins: 3
                }
                radius: 8
                color: (gridCell.isSelected || cellMouse.containsMouse) ? launcherBody.palette.chip : "transparent"
                border.width: gridCell.isSelected ? 1 : 0
                border.color: gridCell.isSelected ? launcherBody.palette.accent : "transparent"

                Column {
                    anchors.centerIn: parent
                    spacing: 5
                    width: parent.width - 8

                    Item {
                        width: 32
                        height: 32
                        anchors.horizontalCenter: parent.horizontalCenter

                        Image {
                            id: appIconImg
                            anchors.fill: parent
                            source: gridCell.resolvedIcon
                            sourceSize: Qt.size(32, 32)
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            cache: false
                            visible: gridCell.resolvedIcon !== "" && status === Image.Ready
                        }

                        Rectangle {
                            anchors.fill: parent
                            width: 32
                            height: 32
                            radius: 8
                            color: launcherBody.palette.chip
                            visible: !appIconImg.visible

                            Text {
                                anchors.centerIn: parent
                                text: (gridCell.modelData.name || "?").charAt(0).toUpperCase()
                                color: launcherBody.palette.text
                                font.pixelSize: 14
                                font.bold: true
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: gridCell.modelData.name || ""
                        color: launcherBody.palette.text
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: cellMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: launcherBody.selectedIndex = gridCell.index
                    onClicked: launcherBody.launchEntry(gridCell.modelData)
                }
            }
        }
    }
}
