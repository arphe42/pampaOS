pragma Singleton
import Quickshell.Io
import QtQuick

QtObject {
    id: state

    property string currentTheme: "catppuccin"
    property string currentLayout: "topbar"
    property bool calOpen: false
    property bool menuOpen: false
    property int monthOffset: 0
    property date nowDate: new Date()
    property int _lastNonce: -1

    function setTheme(name) {
        currentTheme = name
    }

    function setLayout(name) {
        currentLayout = name
    }

    function cycleTheme() {
        currentTheme = (currentTheme === "catppuccin") ? "nord" : "catppuccin"
    }

    function cycleLayout() {
        currentLayout = (currentLayout === "topbar") ? "dualbar" : "topbar"
    }

    function toggleMenu() {
        menuOpen = !menuOpen
        if (menuOpen) {
            calOpen = false
        }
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
}
