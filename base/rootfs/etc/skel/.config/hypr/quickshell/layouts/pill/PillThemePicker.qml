import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: themePickerBody
    required property var palette
    required property var availableThemes
    required property var themeState
    spacing: 8

    property int carouselIndex: 0

    function stepCarousel(delta) {
        const n = availableThemes.length
        if (n <= 0) return
        carouselIndex = (carouselIndex + delta + n) % n
        const maxX = Math.max(0, themeFlick.contentWidth - themeFlick.width)
        themeFlick.contentX = Math.max(0, Math.min(maxX, carouselIndex * 132))
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 4

        Text {
            text: "THÈMES"
            color: themePickerBody.palette.muted
            font.pixelSize: 11
            font.bold: true
            Layout.fillWidth: true
        }

        Rectangle {
            width: 22
            height: 22
            radius: 6
            color: prevThemeMouse.containsMouse ? themePickerBody.palette.chip : "transparent"

            Text {
                anchors.centerIn: parent
                text: "‹"
                color: themePickerBody.palette.text
                font.pixelSize: 14
            }

            MouseArea {
                id: prevThemeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: themePickerBody.stepCarousel(-1)
            }
        }

        Rectangle {
            width: 22
            height: 22
            radius: 6
            color: nextThemeMouse.containsMouse ? themePickerBody.palette.chip : "transparent"

            Text {
                anchors.centerIn: parent
                text: "›"
                color: themePickerBody.palette.text
                font.pixelSize: 14
            }

            MouseArea {
                id: nextThemeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: themePickerBody.stepCarousel(1)
            }
        }

        Rectangle {
            width: 22
            height: 22
            radius: 6
            color: closePickerMouse.containsMouse ? themePickerBody.palette.chip : "transparent"

            Text {
                anchors.centerIn: parent
                text: "✕"
                color: themePickerBody.palette.text
                font.pixelSize: 12
            }

            MouseArea {
                id: closePickerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (themePickerBody.themeState) themePickerBody.themeState.themePickerOpen = false
                }
            }
        }
    }

    Flickable {
        id: themeFlick
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: themePickerBody.availableThemes.length * 132
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Row {
            height: parent.height
            spacing: 8

            Repeater {
                model: themePickerBody.availableThemes

                Rectangle {
                    id: themeCard
                    required property var modelData
                    required property int index
                    readonly property bool selected: themePickerBody.themeState && themePickerBody.themeState.currentTheme === modelData.id
                    readonly property bool focused: themePickerBody.carouselIndex === index

                    width: 124
                    height: 82
                    anchors.verticalCenter: parent.verticalCenter
                    radius: 10
                    color: modelData.surface
                    border.width: selected ? 2 : (focused ? 1.5 : 1)
                    border.color: selected ? themePickerBody.palette.accent : (focused || themeCardMouse.containsMouse ? themePickerBody.palette.text : themePickerBody.palette.muted)

                    Column {
                        anchors {
                            fill: parent
                            margins: 8
                        }
                        spacing: 8

                        Text {
                            text: modelData.label
                            color: modelData.text
                            font.pixelSize: 12
                            font.bold: selected || focused
                            elide: Text.ElideRight
                            width: parent.width
                        }

                        Row {
                            spacing: 6

                            Rectangle { width: 15; height: 15; radius: 8; color: modelData.bg }
                            Rectangle { width: 15; height: 15; radius: 8; color: modelData.surface }
                            Rectangle { width: 15; height: 15; radius: 8; color: modelData.accent }
                        }
                    }

                    MouseArea {
                        id: themeCardMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            themePickerBody.carouselIndex = index
                            if (themePickerBody.themeState) {
                                themePickerBody.themeState.currentTheme = modelData.id
                                themePickerBody.themeState.themePickerOpen = false
                            }
                        }
                    }
                }
            }
        }
    }
}
