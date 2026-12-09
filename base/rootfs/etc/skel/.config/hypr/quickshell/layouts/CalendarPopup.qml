import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import ".."

Scope {
    id: calRoot
    required property var palette

    ListModel {
        id: calModel
    }

    function rebuildCalendar() {
        calModel.clear()
        const base = new Date(ThemeState.nowDate.getFullYear(), ThemeState.nowDate.getMonth() + ThemeState.monthOffset, 1)
        const year = base.getFullYear()
        const month = base.getMonth()
        const startDow = (base.getDay() + 6) % 7
        const daysInMonth = new Date(year, month + 1, 0).getDate()

        for (let i = 0; i < startDow; i++) {
            calModel.append({ day: "", isToday: false })
        }

        const today = new Date()
        for (let d = 1; d <= daysInMonth; d++) {
            const isToday = (
                d === today.getDate() &&
                month === today.getMonth() &&
                year === today.getFullYear()
            )
            calModel.append({ day: String(d), isToday: isToday })
        }
    }

    Component.onCompleted: rebuildCalendar()

    Connections {
        target: ThemeState
        function onMonthOffsetChanged() { calRoot.rebuildCalendar() }
        function onNowDateChanged() { calRoot.rebuildCalendar() }
        function onCalOpenChanged() {
            if (ThemeState.calOpen) {
                ThemeState.monthOffset = 0
                calRoot.rebuildCalendar()
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            visible: ThemeState.calOpen

            property bool centeredMode: ThemeState.currentLayout === "ultrawide"

            anchors {
                top: true
                left: !centeredMode
            }
            margins {
                top: 48
                left: centeredMode ? 0 : 10
            }

            implicitWidth: 388
            implicitHeight: 330
            onImplicitHeightChanged: ThemeState.calHeight = implicitHeight
            Component.onCompleted: ThemeState.calHeight = implicitHeight
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Rectangle {
                anchors.fill: parent
                radius: 12
                color: calRoot.palette.surface
                border.width: 1
                border.color: calRoot.palette.accent

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 28
                            radius: 7
                            color: calRoot.palette.bg

                            Text {
                                anchors.centerIn: parent
                                text: "◀"
                                color: calRoot.palette.accent
                                font.pixelSize: 14
                                font.bold: true
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ThemeState.monthOffset -= 1
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: {
                                const d = new Date(ThemeState.nowDate.getFullYear(), ThemeState.nowDate.getMonth() + ThemeState.monthOffset, 1)
                                const s = Qt.formatDate(d, "MMMM yyyy")
                                return s.charAt(0).toUpperCase() + s.slice(1)
                            }
                            color: calRoot.palette.accent
                            font.pixelSize: 15
                            font.bold: true

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ThemeState.monthOffset = 0
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 28
                            radius: 7
                            color: calRoot.palette.bg

                            Text {
                                anchors.centerIn: parent
                                text: "▶"
                                color: calRoot.palette.accent
                                font.pixelSize: 14
                                font.bold: true
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ThemeState.monthOffset += 1
                            }
                        }
                    }

                    GridLayout {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.fillWidth: false
                        Layout.maximumWidth: 360
                        columns: 7
                        rowSpacing: 4
                        columnSpacing: 4

                        Repeater {
                            model: ["L", "M", "M", "J", "V", "S", "D"]

                            Text {
                                required property string modelData
                                Layout.preferredWidth: 48
                                Layout.minimumWidth: 48
                                Layout.preferredHeight: 24
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: modelData
                                color: calRoot.palette.muted
                                font.pixelSize: 13
                                font.bold: true
                            }
                        }

                        Repeater {
                            model: calModel

                            Rectangle {
                                required property string day
                                required property bool isToday
                                Layout.preferredWidth: 48
                                Layout.minimumWidth: 48
                                Layout.preferredHeight: 34
                                radius: 6
                                color: isToday ? calRoot.palette.accent : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: day
                                    color: isToday ? calRoot.palette.accentText : calRoot.palette.text
                                    font.bold: isToday
                                    font.pixelSize: 13
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
