pragma Singleton
import Quickshell.Io
import QtQuick

QtObject {
    id: state

    property string currentTheme: "catppuccin"
    property string currentLayout: "pill"
    property bool calOpen: false
    property bool menuOpen: false
    property bool launcherOpen: false
    property bool themePickerOpen: false
    property bool notifOpen: false
    property bool ctrlOpen: false
    property int calHeight: 0
    property int monthOffset: 0
    property date nowDate: new Date()
    property var notifHistory: []
    property var notifPopups: []
    property int _lastNonce: -1
    property int _lastCtrlNonce: -1

    signal notifDismissed(int id)
    signal notifCleared()

    property var saveProc: Process {
        command: ["true"]
    }

    function savePrefs() {
        const jsonStr = JSON.stringify({
            currentTheme: state.currentTheme,
            currentLayout: state.currentLayout
        })
        saveProc.running = false
        saveProc.command = [
            "/home/raphael/.config/hypr/quickshell/scripts/save-theme.sh",
            jsonStr
        ]
        saveProc.running = true
    }

    function setTheme(name) {
        currentTheme = name
        savePrefs()
    }

    function setLayout(name) {
        currentLayout = name
        savePrefs()
    }

    function cycleTheme() {
        currentTheme = (currentTheme === "catppuccin") ? "nord" : "catppuccin"
        savePrefs()
    }

    function cycleLayout() {
        currentLayout = (currentLayout === "topbar") ? "dualbar" : "topbar"
        savePrefs()
    }

    function toggleMenu() {
        menuOpen = !menuOpen
        if (menuOpen) {
            calOpen = false
            notifOpen = false
            ctrlOpen = false
        }
    }

    function toggleCtrl() {
        ctrlOpen = !ctrlOpen
        if (ctrlOpen) {
            calOpen = false
            notifOpen = false
            menuOpen = false
        }
    }

    function dismissNotifPopup(id) {
        notifPopups = notifPopups.filter(function(item) {
            return item.id !== id
        })
    }

    function removeNotif(id) {
        notifHistory = notifHistory.filter(function(item) {
            return item.id !== id
        })
        dismissNotifPopup(id)
        notifDismissed(id)
    }

    function clearNotifs() {
        notifHistory = []
        notifPopups = []
        notifCleared()
    }

    property var prefLoader: FileView {
        path: "/home/raphael/.local/state/quickshell/theme.json"
        watchChanges: false
        onLoaded: {
            try {
                const data = JSON.parse(text())
                if (typeof data.currentTheme === "string" && data.currentTheme.length > 0) {
                    state.currentTheme = data.currentTheme
                }
                if (typeof data.currentLayout === "string" && data.currentLayout.length > 0) {
                    state.currentLayout = data.currentLayout
                }
            } catch (e) {
            }
        }
    }

    Component.onCompleted: {
        prefLoader.reload()
    }

    property var tickTimer: Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: state.nowDate = new Date()
    }

    property var toggleWatcher: FileView {
        path: "/tmp/qs-menu-toggle.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text())
                if (typeof data.nonce === "number") {
                    if (state._lastNonce !== -1 && data.nonce !== state._lastNonce) {
                        state.toggleMenu()
                    }
                    state._lastNonce = data.nonce
                }
            } catch (e) {
            }
        }
    }

    property var ctrlWatcher: FileView {
        path: "/tmp/qs-ctrl-toggle.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text())
                if (typeof data.nonce === "number") {
                    if (state._lastCtrlNonce !== -1 && data.nonce !== state._lastCtrlNonce) {
                        state.toggleCtrl()
                    }
                    state._lastCtrlNonce = data.nonce
                }
            } catch (e) {
            }
        }
    }
}

