import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: mediaPanel
    property real savedScrollX: 0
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
    spacing: 8
    Component.onCompleted: if (visible) ctrl.refreshMedia()
    onVisibleChanged: if (visible) ctrl.refreshMedia()
    Timer { interval: 2000; repeat: true; running: mediaPanel.visible && mediaPanel.opacity > 0; onTriggered: ctrl.refreshMedia() }
    Item {
        Layout.fillWidth: true
        implicitHeight: 30
        visible: ctrl.playersModel.count > 0
        clip: true

         Connections {
            target: ctrl.playersModel
            function onModelAboutToBeReset() { mediaPanel.savedScrollX = sourcesFlick.contentX }
            function onCountChanged() {
                const maxX = Math.max(0, sourcesFlick.contentWidth - sourcesFlick.width)
                sourcesFlick.contentX = Math.max(0, Math.min(maxX, mediaPanel.savedScrollX))
            }
        }

        Flickable {
            id: sourcesFlick
            anchors.fill: parent
            contentWidth: sourcesRow.implicitWidth
            contentHeight: height
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            WheelHandler {
                onWheel: function(event) {
                    const rawDelta = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y) ? event.angleDelta.x : event.angleDelta.y
                    if (rawDelta === 0) return
                    const step = rawDelta > 0 ? -48 : 48
                    const maxX = Math.max(0, sourcesFlick.contentWidth - sourcesFlick.width)
                    sourcesFlick.contentX = Math.max(0, Math.min(maxX, sourcesFlick.contentX + step))
                    mediaPanel.savedScrollX = sourcesFlick.contentX
                }
            }

            Row {
                id: sourcesRow
                height: parent.height
                spacing: 6

                Repeater {
                    model: ctrl.playersModel
                    Rectangle {
                        height: 28
                        width: Math.min(180, Math.max(76, pLabel.implicitWidth + 20))
                        radius: 7
                        color: ctrl.selectedPlayer === model.rawName ? cAccent : cBg
                        border.width: 1
                        border.color: ctrl.selectedPlayer === model.rawName ? cAccent : cChip

                        Text {
                            id: pLabel
                            anchors.centerIn: parent
                            width: parent.width - 12
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: model.label
                            color: ctrl.selectedPlayer === model.rawName ? cAccentText : cText
                            font.pixelSize: 11
                            font.bold: ctrl.selectedPlayer === model.rawName
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ctrl.selectPlayer(model.rawName)
                        }
                    }
                }
            }
        }
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 158
        radius: 10
        color: cBg
        border.width: 1
        border.color: cChip
        RowLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 12
            Rectangle {
                width: 132; height: 132; radius: 8; clip: true
                color: cSurface; border.width: 1; border.color: cChip
                Text { anchors.centerIn: parent; visible: artImg.status !== Image.Ready; text: "♪"; color: cAccent; font.pixelSize: 34 }
                Image { id: artImg; anchors.fill: parent; source: ctrl.mediaArt; fillMode: Image.PreserveAspectCrop; asynchronous: true; visible: status === Image.Ready }
            }
            ColumnLayout {
                Layout.fillWidth: true; Layout.alignment: Qt.AlignVCenter; spacing: 6
                Text { Layout.fillWidth: true; text: ctrl.mediaTitle; color: cText; font.pixelSize: 15; font.bold: true; elide: Text.ElideRight }
                Text { Layout.fillWidth: true; text: ctrl.mediaArtist ? (ctrl.mediaArtist + " - " + ctrl.mediaStatus) : ctrl.mediaStatus; color: cMuted; font.pixelSize: 11; elide: Text.ElideRight }
                RowLayout {
                    spacing: 8
                    Rectangle { width: 38; height: 30; radius: 7; color: cChip; Text { anchors.centerIn: parent; text: "|<"; color: cText; font.pixelSize: 11; font.bold: true } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ctrl.mediaPrev() } }
                    Rectangle { width: 48; height: 30; radius: 7; color: ctrl.mediaStatus === "Playing" ? cAccent : cChip; Text { anchors.centerIn: parent; text: ctrl.mediaStatus === "Playing" ? "II" : ">"; color: ctrl.mediaStatus === "Playing" ? cAccentText : cText; font.pixelSize: 11; font.bold: true } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ctrl.mediaPlayPause() } }
                    Rectangle { width: 38; height: 30; radius: 7; color: cChip; Text { anchors.centerIn: parent; text: ">|"; color: cText; font.pixelSize: 11; font.bold: true } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ctrl.mediaNext() } }
                }
            }
        }
    }
}
