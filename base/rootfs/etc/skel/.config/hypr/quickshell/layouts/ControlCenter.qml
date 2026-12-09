import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import ".."
import "./control"

Scope {
    id: ctrlRoot
    required property var palette

    property bool btPowered: false
    property bool btMenuOpen: false
    property bool btScanning: false
    property string btMessage: ""

    property var _rawDevices: []
    property var _pairedMacs: ({})
    property var _connectedMacs: ({})

    property alias knownModel: btKnownModel
    property alias discoveredModel: btDiscoveredModel

    ListModel { id: btKnownModel }
    ListModel { id: btDiscoveredModel }

    property int volPercent: 50
    property bool volMuted: false
    property bool volMenuOpen: false

    property alias sinksModel: audioSinksModel
    property alias appsModel: audioAppsModel

    ListModel { id: audioSinksModel }
    ListModel { id: audioAppsModel }

    function scheduleMasterVolumeSync() {
        volDebounceTimer.restart()
    }

    function rebuildDeviceModels() {
        btKnownModel.clear()
        btDiscoveredModel.clear()

        for (let i = 0; i < _rawDevices.length; i++) {
            const dev = _rawDevices[i]
            const mac = dev.mac
            const isPaired = !!_pairedMacs[mac]
            const isConnected = !!_connectedMacs[mac]

            if (isPaired || isConnected) {
                btKnownModel.append({
                    mac: mac,
                    name: dev.name,
                    paired: isPaired,
                    connected: isConnected
                })
            } else {
                btDiscoveredModel.append({
                    mac: mac,
                    name: dev.name
                })
            }
        }
    }

    function refreshAll() {
        refreshBluetooth()
        refreshAudio()
    }

    function refreshBluetooth() {
        btPowerProc.running = true
        btDevicesProc.running = true
    }

    function refreshAudio() {
        volGetProc.running = true
        audioSinksProc.running = true
        audioAppsProc.running = true
    }

    function setMasterVolume(pct) {
        const clamped = Math.max(0, Math.min(100, Math.round(pct)))
        ctrlRoot.volPercent = clamped
        volSetProc.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", clamped + "%"]
        volSetProc.running = true
    }

    function toggleMasterMute() {
        volMuteProc.command = ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]
        volMuteProc.running = true
    }

    function selectSink(sinkId) {
        sinkSetProc.command = ["wpctl", "set-default", String(sinkId)]
        sinkSetProc.running = true
    }

    function setAppVolume(streamIds, pct) {
        const clamped = Math.max(0, Math.min(100, Math.round(pct)))
        for (let i = 0; i < audioAppsModel.count; i++) {
            if (audioAppsModel.get(i).streamIds === streamIds) {
                audioAppsModel.setProperty(i, "volume", clamped)
            }
        }
        const ids = String(streamIds).split(",")
        for (let j = 0; j < ids.length; j++) {
            if (ids[j] !== "") {
                Quickshell.execDetached(["wpctl", "set-volume", ids[j], clamped + "%"])
            }
        }
        audioRefreshTimer.restart()
    }

    function toggleAppMute(streamIds) {
        for (let i = 0; i < audioAppsModel.count; i++) {
            if (audioAppsModel.get(i).streamIds === streamIds) {
                audioAppsModel.setProperty(i, "muted", !audioAppsModel.get(i).muted)
            }
        }
        const ids = String(streamIds).split(",")
        for (let j = 0; j < ids.length; j++) {
            if (ids[j] !== "") {
                Quickshell.execDetached(["wpctl", "set-mute", ids[j], "toggle"])
            }
        }
        audioRefreshTimer.restart()
    }

    function togglePower() {
        btPowerSetProc.command = ["bluetoothctl", "power", btPowered ? "off" : "on"]
        btPowerSetProc.running = true
    }

    function toggleScan() {
        if (!btScanning) {
            ctrlRoot.btScanning = true
            ctrlRoot.btMessage = "Scan en cours (5 s)..."
            btScanProc.running = true
            btMidRefreshTimer.restart()
        } else {
            stopScanAndRefresh()
        }
    }

    function stopScanAndRefresh() {
        btMidRefreshTimer.stop()
        if (btScanProc.running) {
            btScanProc.running = false
        }
        btScanning = false
        btMessage = ""
        btScanOffProc.running = true
    }

    function pairAndTrustDevice(mac) {
        ctrlRoot.btMessage = "Appairage en cours..."
        btPairProc.command = ["sh", "-c", "bluetoothctl pair \"" + mac + "\" && bluetoothctl trust \"" + mac + "\""]
        btPairProc.running = true
    }

    function toggleDevice(mac, connected) {
        btConnProc.command = ["bluetoothctl", connected ? "disconnect" : "connect", mac]
        btConnProc.running = true
    }

    function forgetDevice(mac) {
        btRemoveProc.command = ["bluetoothctl", "remove", mac]
        btRemoveProc.running = true
    }

    Process {
        id: volGetProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: SplitParser {
            onRead: function(line) {
                const m = line.match(/Volume:\s*([0-9.]+)/i)
                if (m) {
                    ctrlRoot.volPercent = Math.round(parseFloat(m[1]) * 100)
                    ctrlRoot.volMuted = line.indexOf("[MUTED]") !== -1
                }
            }
        }
    }

    Process { id: volSetProc; onExited: audioRefreshTimer.restart() }
    Process { id: volMuteProc; onExited: audioRefreshTimer.restart() }
    Process { id: sinkSetProc; onExited: audioRefreshTimer.restart() }

    Process {
        id: audioSinksProc
        property bool inSinks: false
        property var parsed: []
        command: ["wpctl", "status"]
        onStarted: { inSinks = false; parsed = [] }
        stdout: SplitParser {
            onRead: function(line) {
                if (line.indexOf("Sinks:") !== -1) { audioSinksProc.inSinks = true; return }
                if (audioSinksProc.inSinks && (line.indexOf("Sources:") !== -1 || line.indexOf("Filters:") !== -1 || line.indexOf("Streams:") !== -1 || line.trim() === "│" || line.trim() === "")) {
                    audioSinksProc.inSinks = false; return
                }
                if (audioSinksProc.inSinks) {
                    const m = line.match(/(\*)?\s*(\d+)\.\s+(.+?)(?:\s+\[vol:.*\])?$/)
                    if (m) {
                        audioSinksProc.parsed.push({ sinkId: parseInt(m[2], 10), name: m[3].trim(), active: m[1] === "*" })
                    }
                }
            }
        }
        onExited: {
            audioSinksModel.clear()
            for (let i = 0; i < parsed.length; i++) audioSinksModel.append(parsed[i])
        }
    }

    Process {
        id: audioAppsProc
        property var parsed: []
        command: ["python3", Quickshell.env("HOME") + "/.config/hypr/quickshell/scripts/audio-streams.py"]
        onStarted: parsed = []
        stdout: SplitParser {
            onRead: function(line) {
                const parts = line.trim().split("|")
                if (parts.length >= 4) {
                    audioAppsProc.parsed.push({
                        streamIds: parts[0],
                        name: parts[1],
                        volume: parseInt(parts[2], 10) || 100,
                        muted: parts[3] === "1"
                    })
                }
            }
        }
        onExited: {
            audioAppsModel.clear()
            for (let i = 0; i < parsed.length; i++) {
                audioAppsModel.append(parsed[i])
            }
        }
    }

    Timer {
        interval: 2000
        running: ctrlRoot.volMenuOpen
        repeat: true
        onTriggered: ctrlRoot.refreshAudio()
    }

    Timer {
        id: volDebounceTimer
        interval: 80
        repeat: false
        onTriggered: {
            volSetProc.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", ctrlRoot.volPercent + "%"]
            volSetProc.running = true
        }
    }

    Timer { id: audioRefreshTimer; interval: 300; repeat: false; onTriggered: ctrlRoot.refreshAudio() }

    Process {
        id: btPowerProc
        command: ["bluetoothctl", "show"]
        stdout: SplitParser {
            onRead: function(line) {
                const m = line.match(/Powered:\s*(yes|no)/i)
                if (m) ctrlRoot.btPowered = (m[1].toLowerCase() === "yes")
            }
        }
    }

    Process {
        id: btDevicesProc
        property var list: []
        command: ["bluetoothctl", "devices"]
        onStarted: list = []
        stdout: SplitParser {
            onRead: function(line) {
                const m = line.match(/^Device\s+([0-9A-F:]{17})\s+(.+)$/i)
                if (m) btDevicesProc.list.push({ mac: m[1].toUpperCase(), name: m[2].trim() })
            }
        }
        onExited: { ctrlRoot._rawDevices = list; btPairedProc.running = true }
    }

    Process {
        id: btPairedProc
        property var map: ({})
        command: ["bluetoothctl", "devices", "Paired"]
        onStarted: map = ({})
        stdout: SplitParser {
            onRead: function(line) {
                const m = line.match(/^Device\s+([0-9A-F:]{17})\s+/i)
                if (m) btPairedProc.map[m[1].toUpperCase()] = true
            }
        }
        onExited: { ctrlRoot._pairedMacs = map; btConnectedProc.running = true }
    }

    Process {
        id: btConnectedProc
        property var map: ({})
        command: ["bluetoothctl", "devices", "Connected"]
        onStarted: map = ({})
        stdout: SplitParser {
            onRead: function(line) {
                const m = line.match(/^Device\s+([0-9A-F:]{17})\s+/i)
                if (m) btConnectedProc.map[m[1].toUpperCase()] = true
            }
        }
        onExited: { ctrlRoot._connectedMacs = map; ctrlRoot.rebuildDeviceModels() }
    }

    Process { id: btPowerSetProc; onExited: function(code) { ctrlRoot.btMessage = (code === 0) ? "" : "Impossible de changer l'état Bluetooth"; btRefreshTimer.restart() } }
    Process {
        id: btScanProc
        command: ["bluetoothctl", "--timeout", "5", "scan", "on"]
        stdout: SplitParser { onRead: function(line) { if (line.match(/Device\s+[0-9A-F:]{17}/i)) btDevicesProc.running = true } }
        onExited: { ctrlRoot.btScanning = false; ctrlRoot.btMessage = ""; ctrlRoot.refreshBluetooth() }
    }
    Process { id: btScanOffProc; command: ["bluetoothctl", "scan", "off"]; onExited: ctrlRoot.refreshBluetooth() }
    Process { id: btPairProc; onExited: function(code) { ctrlRoot.btMessage = (code === 0) ? "Appareil appairé et approuvé" : "Échec de l'appairage"; btRefreshTimer.restart() } }
    Process { id: btConnProc; onExited: function(code) { ctrlRoot.btMessage = (code === 0) ? "" : "Échec connexion/déconnexion"; btRefreshTimer.restart() } }
    Process { id: btRemoveProc; onExited: function(code) { ctrlRoot.btMessage = (code === 0) ? "Appareil oublié" : "Impossible d'oublier l'appareil"; btRefreshTimer.restart() } }

    Timer { id: btMidRefreshTimer; interval: 2500; repeat: false; onTriggered: { if (ctrlRoot.btScanning) btDevicesProc.running = true } }
    Timer { id: btRefreshTimer; interval: 400; repeat: false; onTriggered: ctrlRoot.refreshBluetooth() }

    Connections {
        target: ThemeState
        function onCtrlOpenChanged() {
            if (ThemeState.ctrlOpen) ctrlRoot.refreshAll()
            else if (!(ThemeState.calOpen && ThemeState.currentLayout === "ultrawide")) {
                ctrlRoot.btMenuOpen = false; ctrlRoot.volMenuOpen = false
                if (ctrlRoot.btScanning) ctrlRoot.stopScanAndRefresh()
            }
        }
        function onCalOpenChanged() {
            if (ThemeState.calOpen && ThemeState.currentLayout === "ultrawide") ctrlRoot.refreshAll()
            else if (!ThemeState.ctrlOpen) {
                ctrlRoot.btMenuOpen = false; ctrlRoot.volMenuOpen = false
                if (ctrlRoot.btScanning) ctrlRoot.stopScanAndRefresh()
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData

            property bool underCalendar: ThemeState.calOpen && ThemeState.currentLayout === "ultrawide"
            visible: (ThemeState.ctrlOpen || underCalendar) && ThemeState.currentLayout !== "pill" && ThemeState.currentLayout !== "ultrawide"

            anchors { top: true; right: !underCalendar }
            margins {
                top: underCalendar ? (48 + (ThemeState.calHeight > 0 ? ThemeState.calHeight : 330) + 6): 48
            // décalage sous le calendrier
                right: underCalendar ? 0 : 12
            }

            implicitWidth: 388
            implicitHeight: mainCol.implicitHeight + 28
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Rectangle {
                anchors.fill: parent
                radius: 12
                color: ctrlRoot.palette.surface
                border.width: 1
                border.color: ctrlRoot.palette.accent

                ColumnLayout {
                    id: mainCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "Panneau de contrôle"
                            color: ctrlRoot.palette.text
                            font.pixelSize: 15
                            font.bold: true
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            width: 24; height: 24; radius: 6; color: ctrlRoot.palette.bg
                            Text { anchors.centerIn: parent; text: "✕"; color: ctrlRoot.palette.muted; font.pixelSize: 12; font.bold: true }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ThemeState.ctrlOpen = false
                                    if (ThemeState.currentLayout === "ultrawide") ThemeState.calOpen = false
                                }
                            }
                        }
                    }

                    VolumeMenu { palette: ctrlRoot.palette; ctrl: ctrlRoot }
                    VolumeMenu { palette: ctrlRoot.palette; ctrl: ctrlRoot }
                    BluetoothCard { palette: ctrlRoot.palette; ctrl: ctrlRoot }
                    BluetoothMenu { palette: ctrlRoot.palette; ctrl: ctrlRoot }

                    Text {
                        visible: ctrlRoot.btMessage !== ""
                        text: ctrlRoot.btMessage
                        color: ctrlRoot.palette.accent
                        font.pixelSize: 11
                    }
                }
            }
        }
    }
}
