//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick

ShellRoot {
    id: root

    Loader {
        id: paletteLoader
        source: {
            switch ((ThemeState.currentTheme || "catppuccin").toLowerCase()) {
                case "catppuccin":
                    return "themes/Catppuccin.qml"
                case "dracula":
                    return "themes/Dracula.qml"
                case "everforest":
                    return "themes/Everforest.qml"
                case "gruvbox":
                    return "themes/Gruvbox.qml"
                case "kanagawa":
                    return "themes/Kanagawa.qml"
                case "nord":
                    return "themes/Nord.qml"
                case "rosepine":
                    return "themes/RosePine.qml"
                case "tokyonight":
                    return "themes/TokyoNight.qml"
                default:
                    return "themes/Catppuccin.qml"
            }
        }
        onLoaded: root.syncAll()
    }

    Loader {
        id: layoutLoader
        active: false
        onLoaded: root.bindPalette(this)
    }

    Loader {
        id: calLoader
        active: false
        onLoaded: root.bindPalette(this)
    }

    Loader {
        id: menuLoader
        active: false
        onLoaded: root.bindPalette(this)
    }

    Loader {
        id: ctrlLoader
        active: false
        onLoaded: root.bindPalette(this)
    }

    Loader {
        id: lockLoader
        active: false
        onLoaded: root.bindPalette(this)
    }

    Loader {
        id: shotLoader
        active: false
        onLoaded: root.bindPalette(this)
    }

    Loader {
        id: notifLoader
        active: false
        onLoaded: root.bindPalette(this)
    }

    function bindPalette(loader) {
        if (loader.item && paletteLoader.item) {
            loader.item.palette = Qt.binding(function() { return paletteLoader.item })
        }
    }

    function syncAll() {
        if (!paletteLoader.item) return

        if (!layoutLoader.active) {
            layoutLoader.active = true
            layoutLoader.setSource("layouts/PillBar.qml", { palette: paletteLoader.item })
        } else {
            bindPalette(layoutLoader)
        }

        calLoader.active = false

        if (!menuLoader.active) {
            menuLoader.active = true
            menuLoader.setSource("layouts/ThemeMenu.qml", { palette: paletteLoader.item })
        } else {
            bindPalette(menuLoader)
        }

        if (!ctrlLoader.active) {
            ctrlLoader.active = true
            ctrlLoader.setSource("layouts/ControlCenter.qml", { palette: paletteLoader.item })
        } else {
            bindPalette(ctrlLoader)
        }

        if (!lockLoader.active) {
            lockLoader.active = true
            lockLoader.setSource("layouts/LockScreen.qml", { palette: paletteLoader.item })
        } else {
            bindPalette(lockLoader)
        }

        if (!shotLoader.active) {
            shotLoader.active = true
            shotLoader.setSource("layouts/ScreenshotMenu.qml", { palette: paletteLoader.item })
        } else {
            bindPalette(shotLoader)
        }

        if (!notifLoader.active) {
            notifLoader.active = true
            notifLoader.setSource("NotificationDaemon.qml", { palette: paletteLoader.item })
        } else {
            bindPalette(notifLoader)
        }
    }

    Component.onCompleted: syncAll()

    IpcHandler {
        target: "launcher"
        function toggle() {
            ThemeState.launcherOpen = !ThemeState.launcherOpen
            if (ThemeState.launcherOpen) {
                ThemeState.calOpen = false
                ThemeState.notifOpen = false
                ThemeState.ctrlOpen = false
                ThemeState.menuOpen = false
            }
        }
    }

    IpcHandler {
        target: "themePicker"
        function toggle() {
            ThemeState.themePickerOpen = !ThemeState.themePickerOpen
            if (ThemeState.themePickerOpen) {
                ThemeState.launcherOpen = false
                ThemeState.calOpen = false
                ThemeState.notifOpen = false
                ThemeState.ctrlOpen = false
                ThemeState.menuOpen = false
            }
        }
    }

    IpcHandler {
        target: "notifications"
        function toggle() {
            ThemeState.notifOpen = !ThemeState.notifOpen
            if (ThemeState.notifOpen) {
                ThemeState.launcherOpen = false
                ThemeState.themePickerOpen = false
                ThemeState.calOpen = false
                ThemeState.ctrlOpen = false
                ThemeState.menuOpen = false
            }
        }
        function clear() {
            ThemeState.clearNotifs()
        }
    }

    IpcHandler {
        target: "lock"
        function lock() {
            if (lockLoader.item) lockLoader.item.lock()
        }
        function unlock() {
            if (lockLoader.item) lockLoader.item.unlock()
        }
    }

    IpcHandler {
        target: "screenshot"
        function open(path: string): void {
            if (shotLoader.item) shotLoader.item.open(path)
        }
        function close(): void {
            if (shotLoader.item) shotLoader.item.close()
        }
    }
}

