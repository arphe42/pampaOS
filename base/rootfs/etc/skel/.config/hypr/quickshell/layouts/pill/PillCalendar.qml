import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: calBody
    required property var palette
    required property var themeState
    spacing: 10

    property int monthOffset: 0
    readonly property date baseDate: (themeState && themeState.nowDate) ? themeState.nowDate : new Date()
    readonly property date viewDate: new Date(baseDate.getFullYear(), baseDate.getMonth() + monthOffset, 1)
    readonly property int year: viewDate.getFullYear()
    readonly property int month: viewDate.getMonth()
    readonly property int today: baseDate.getDate()
    readonly property bool isCurrentMonth: year === baseDate.getFullYear() && month === baseDate.getMonth()
    readonly property int firstDaySun: new Date(year, month, 1).getDay()
    readonly property int daysInMonth: new Date(year, month + 1, 0).getDate()
    readonly property int cellSize: Math.max(24, Math.floor((width - 24) / 7))

    onVisibleChanged: {
        if (visible) monthOffset = 0
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 4

        Rectangle {
            Layout.fillWidth: true
            height: 28
            radius: 6
            color: monthTitleMouse.containsMouse && calBody.monthOffset !== 0 ? calBody.palette.chip : "transparent"

            Text {
                anchors {
                    left: parent.left
                    leftMargin: 4
                    verticalCenter: parent.verticalCenter
                }
                text: Qt.formatDateTime(calBody.viewDate, "MMMM yyyy")
                color: calBody.palette.text
                font.pixelSize: 15
                font.bold: true
            }

            MouseArea {
                id: monthTitleMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: calBody.monthOffset = 0
            }
        }

        Rectangle {
            width: 24
            height: 24
            radius: 6
            color: prevMonthMouse.containsMouse ? calBody.palette.chip : "transparent"

            Text {
                anchors.centerIn: parent
                text: "‹"
                color: calBody.palette.text
                font.pixelSize: 16
            }

            MouseArea {
                id: prevMonthMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: calBody.monthOffset -= 1
            }
        }

        Rectangle {
            width: 24
            height: 24
            radius: 6
            color: nextMonthMouse.containsMouse ? calBody.palette.chip : "transparent"

            Text {
                anchors.centerIn: parent
                text: "›"
                color: calBody.palette.text
                font.pixelSize: 16
            }

            MouseArea {
                id: nextMonthMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: calBody.monthOffset += 1
            }
        }

        Rectangle {
            width: 24
            height: 24
            radius: 6
            color: closeCalMouse.containsMouse ? calBody.palette.chip : "transparent"

            Text {
                anchors.centerIn: parent
                text: "✕"
                color: calBody.palette.text
                font.pixelSize: 13
            }

            MouseArea {
                id: closeCalMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (calBody.themeState) calBody.themeState.calOpen = false
                }
            }
        }
    }

    Grid {
        Layout.alignment: Qt.AlignHCenter
        columns: 7
        columnSpacing: 4
        rowSpacing: 8

        Repeater {
            model: ["D", "L", "M", "M", "J", "V", "S"]
            Item {
                required property string modelData
                width: calBody.cellSize
                height: 24

                Text {
                    anchors.centerIn: parent
                    text: modelData
                    color: calBody.palette.muted
                    font.pixelSize: 13
                    font.bold: true
                }
            }
        }

        Repeater {
            model: calBody.firstDaySun
            Item {
                width: calBody.cellSize
                height: 32
            }
        }

        Repeater {
            model: calBody.daysInMonth
            Item {
                required property int index
                readonly property int dayNum: index + 1
                readonly property bool isToday: calBody.isCurrentMonth && dayNum === calBody.today
                width: calBody.cellSize
                height: 32

                Rectangle {
                    anchors.centerIn: parent
                    width: 28
                    height: 28
                    radius: 7
                    color: isToday ? calBody.palette.accent : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: dayNum.toString()
                        color: isToday ? calBody.palette.surface : calBody.palette.text
                        font.pixelSize: 13
                        font.bold: isToday
                    }
                }
            }
        }
    }
}
