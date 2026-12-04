import Quickshell
import QtQuick

ShellRoot {
    id: root

    property string activeLayoutSource: {
        switch (ThemeState.currentLayout) {
        case "dualbar":
            return "layouts/DualBar.qml"
        case "topbar":
        default:
            return "layouts/TopBar.qml"
        }
    }

    Loader {
        id: paletteLoader
        source: {
            switch (ThemeState.currentTheme) {
            case "nord":
                return "themes/Nord.qml"
            case "catppuccin":
            default:
                return "themes/Catppuccin.qml"
            }
        }
        onLoaded: root.syncAll()
    }

    Loader { id: layoutLoader; active: false }
    Loader { id: calLoader; active: false }
    Loader { id: menuLoader; active: false }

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
        }
        bindPalette(layoutLoader)

        if (!calLoader.active) {
            calLoader.active = true
            calLoader.setSource("layouts/CalendarPopup.qml", { palette: paletteLoader.item })
        }
        bindPalette(calLoader)

        if (!menuLoader.active) {
            menuLoader.active = true
            menuLoader.setSource("layouts/ThemeMenu.qml", { palette: paletteLoader.item })
        }
        bindPalette(menuLoader)
    }

    onActiveLayoutSourceChanged: syncAll()
    Component.onCompleted: syncAll()
}
