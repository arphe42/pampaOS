import Quickshell
import Quickshell.Wayland
import QtQuick
import ".."
import "pill"

Scope {
    id: layoutRoot
    required property var palette

    readonly property var availableThemes: [
        { id: "catppuccin", label: "Catppuccin", bg: "#181825", surface: "#1e1e2e", accent: "#89b4fa", text: "#cdd6f4" },
        { id: "dracula", label: "Dracula", bg: "#21222c", surface: "#282a36", accent: "#bd93f9", text: "#f8f8f2" },
        { id: "everforest", label: "Everforest", bg: "#232a2e", surface: "#2d353b", accent: "#a7c080", text: "#d3c6aa" },
        { id: "gruvbox", label: "Gruvbox", bg: "#1d2021", surface: "#282828", accent: "#fabd2f", text: "#ebdbb2" },
        { id: "kanagawa", label: "Kanagawa", bg: "#16161d", surface: "#1f1f28", accent: "#7e9cd8", text: "#dcd7ba" },
        { id: "nord", label: "Nord", bg: "#2e3440", surface: "#3b4252", accent: "#88c0d0", text: "#eceff4" },
        { id: "rosepine", label: "RosePine", bg: "#191724", surface: "#1f1d2e", accent: "#c4a7e7", text: "#e0def4" },
        { id: "tokyonight", label: "TokyoNight", bg: "#16161e", surface: "#1a1b26", accent: "#7aa2f7", text: "#c0caf5" }
    ]

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: barWindow
            required property var modelData
            screen: modelData

            readonly property bool isLauncher: ThemeState.launcherOpen
            readonly property bool isThemePicker: ThemeState.themePickerOpen
            readonly property bool isCalOpen: ThemeState.calOpen
            readonly property bool isNotifOpen: ThemeState.notifOpen
            readonly property bool isCtrlOpen: ThemeState.ctrlOpen
            readonly property bool isOverlayMode: isLauncher || isThemePicker || isCalOpen || isNotifOpen || isCtrlOpen

            readonly property int expandedWidth: Math.round((screen ? screen.width : 1920) * (
                isThemePicker ? 0.16 : (isLauncher ? 0.15 : 0.20)
            ))
            readonly property int compactWidth: Qt.formatDateTime(ThemeState.nowDate, "ddd d MMM — HH:mm").length * 8 + 36
            readonly property bool isExpanded: isOverlayMode || barHover.hovered || ThemeState.menuOpen
            readonly property int targetHeight: isThemePicker ? 152 : (isCalOpen ? 375 : (isNotifOpen ? 360 : (isLauncher ? 460 : 36)))

            anchors {
                top: true
            }

            margins {
                top: 6
            }

            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: isLauncher ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            implicitWidth: Math.max(expandedWidth, Math.round((screen ? screen.width : 1920) * 0.20))
            implicitHeight: targetHeight
            color: "transparent"
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: 36

            Rectangle {
                id: pillRect
                visible: !barWindow.isCtrlOpen
                anchors {
                    horizontalCenter: parent.horizontalCenter
                    top: parent.top
                }
                width: (barWindow.isCalOpen || barWindow.isNotifOpen) ? 420 : Math.max(barWindow.compactWidth, barWindow.isExpanded ? barWindow.expandedWidth : barWindow.compactWidth)
                height: barWindow.targetHeight
                radius: 12
                color: layoutRoot.palette.surface
                border.width: 1
                border.color: layoutRoot.palette.accent
                clip: true

                Behavior on width {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on height {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }

                HoverHandler {
                    id: barHover
                    acceptedDevices: PointerDevice.AllDevices
                }

                PillTopStrip {
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                    }
                    height: 36
                    visible: !barWindow.isOverlayMode
                    palette: layoutRoot.palette
                    barWindow: barWindow
                    themeState: ThemeState
                }

                PillCalendar {
                    anchors {
                        fill: parent
                        margins: 14
                    }
                    visible: barWindow.isCalOpen
                    palette: layoutRoot.palette
                    themeState: ThemeState
                }

                PillNotifications {
                    anchors {
                        fill: parent
                        margins: 12
                    }
                    visible: barWindow.isNotifOpen
                    palette: layoutRoot.palette
                    themeState: ThemeState
                }

                PillThemePicker {
                    anchors {
                        fill: parent
                        margins: 12
                    }
                    visible: barWindow.isThemePicker
                    palette: layoutRoot.palette
                    availableThemes: layoutRoot.availableThemes
                    themeState: ThemeState
                }

                PillLauncher {
                    anchors {
                        fill: parent
                        margins: 12
                    }
                    visible: barWindow.isLauncher
                    palette: layoutRoot.palette
                    isLauncher: barWindow.isLauncher
                    themeState: ThemeState
                }
            }
        }
    }

    PillControlCenter {
        palette: layoutRoot.palette
        themeState: ThemeState
    }
}

