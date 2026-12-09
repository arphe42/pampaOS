//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick

ShellRoot {
    id: root

    property string activeLayoutSource: {
        switch (ThemeState.currentLayout) {
            case "dualbar":
                return "layouts/DualBar.qml"
            case "topbar":
                return "layouts/TopBar.qml"
            case "ultrawide":
            case "pill":
            default:
                return "layouts/PillBar.qml"
        }
    }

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

    function bindPalette(loader) {
        if (loader.item && paletteLoader.item) {
            loader.item.palette = Qt.binding(function() { return paletteLoader.item })
        }
    }

    function syncAll() {
        if (!paletteLoader.item) return

        if (!layoutLoader.active || layoutLoader.source.toString().indexOf(activeLayoutSource) === -1) {
            layoutLoader.active = true
            layoutLoader.setSource(activeLayoutSource, { palette: paletteLoader.item })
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
    }

    onActiveLayoutSourceChanged: syncAll()
    Component.onCompleted: syncAll()

    IpcHandler {
        target: "launcher"
        function toggle() {
            ThemeState.launcherOpen = !ThemeState.launcherOpen
            if (ThemeState.launcherOpen) {
                ThemeState.calOpen = false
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
                    ThemeState.ctrlOpen = false
                    ThemeState.menuOpen = false
                }
            }
        }
}
