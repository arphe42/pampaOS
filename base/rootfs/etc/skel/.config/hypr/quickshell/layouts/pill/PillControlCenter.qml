import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "../control"

Variants {
    id: ctrlVariants
    model: Quickshell.screens
    required property var palette
    required property var themeState

    PanelWindow {
        id: ctrlOverlayWindow
        required property var modelData
        readonly property var pal: ctrlVariants.palette || ({
            bg: "#181825", surface: "#1e1e2e", chip: "#313244",
            text: "#cdd6f4", muted: "#a6adc8", accent: "#89b4fa"
        })
        readonly property bool isCtrlOpen: !!(ctrlVariants.themeState && ctrlVariants.themeState.ctrlOpen)
            onIsCtrlOpenChanged: if (isCtrlOpen) { pillCtrl.activeTab = ""; pillCtrl.refreshAll() }
        readonly property real uiScale: 1.18

        screen: modelData
        visible: isCtrlOpen

        anchors {
            top: true
            left: true
        }
        margins {
            top: 6
            left: Math.round(((screen ? screen.width : 5120) - implicitWidth) / 2)
        }

        implicitWidth: 445
        implicitHeight: 860
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: isCtrlOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        Rectangle {
            id: ctrlCard
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            readonly property int collapsedCtrlHeight: Math.round(tabsRow.implicitHeight * ctrlOverlayWindow.uiScale) + 28
            readonly property int expandedCtrlHeight: Math.min(840, Math.max(collapsedCtrlHeight, Math.round(ctrlCol.implicitHeight * ctrlOverlayWindow.uiScale) + 32))
            width: ctrlOverlayWindow.isCtrlOpen ? 445 : 200
            height: !ctrlOverlayWindow.isCtrlOpen ? 36 : (pillCtrl.activeTab === "" ? collapsedCtrlHeight : expandedCtrlHeight)
            radius: 14
            color: ctrlOverlayWindow.pal.surface
            border.width: 1.5
            border.color: ctrlOverlayWindow.pal.accent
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

            Item {
                id: ctrlBody
                x: 12
                y: 12
                width: (ctrlCard.width - 24) / ctrlOverlayWindow.uiScale
                height: ctrlCol.implicitHeight
                scale: ctrlOverlayWindow.uiScale
                transformOrigin: Item.TopLeft
                visible: ctrlOverlayWindow.isCtrlOpen

                QtObject {
                    id: pillCtrl
                    property string activeTab: ""
                    property int volPercent: 50
                    property bool volMuted: false
                    property bool volMenuOpen: true
                    property bool btPowered: false
                    property bool btScanning: false
                    property bool btMenuOpen: true
                    property string btMessage: ""
                    property string mediaTitle: "Aucun media"
                    property string mediaArtist: ""
                    property string mediaArt: ""
                    property string selectedPlayer: ""
                    property bool manualSelection: false
                    property ListModel playersModel: ListModel {}
                    property string mediaStatus: "Stopped"
                    property string netStatus: "Deconnecte"
                    property string netDetails: ""
                    property bool wifiEnabled: true
                    property var _rawDevices: []
                    property var _pairedMacs: ({})
                    property var _connectedMacs: ({})
                    property ListModel sinksModel: ListModel {}
                    property ListModel appsModel: ListModel {}
                    property ListModel knownModel: ListModel {}
                    property ListModel availModel: ListModel {}
                    property ListModel discoveredModel: ListModel {}

                    function toggleTab(tab) {
                        pillCtrl.activeTab = (pillCtrl.activeTab === tab) ? "" : tab
                        if (pillCtrl.activeTab === "vol") refreshAudio()
                        else if (pillCtrl.activeTab === "bt") refreshBluetooth()
                        else if (pillCtrl.activeTab === "media") refreshMedia()
                        else if (pillCtrl.activeTab === "net") refreshNetwork()
                    }
                    function refreshAll() { refreshAudio(); refreshBluetooth(); refreshMedia(); refreshNetwork() }
                    function refreshApps() { audioAppsProc.running = true }
                    function setAppVolume(streamIds, pct) {
                        const clamped = Math.max(0, Math.min(100, Math.round(pct)))
                        const ratio = (clamped / 100.0).toFixed(2)
                        for (let i = 0; i < appsModel.count; i++) {
                            if (appsModel.get(i).streamIds === streamIds) appsModel.setProperty(i, "volume", clamped)
                        }
                        const ids = String(streamIds).split(",")
                        for (let j = 0; j < ids.length; j++) {
                            if (ids[j] !== "") Quickshell.execDetached(["wpctl", "set-volume", ids[j], ratio])
                        }
                        audioAppsTimer.restart()
                    }
                    function toggleAppMute(streamIds) {
                        for (let i = 0; i < appsModel.count; i++) {
                            if (appsModel.get(i).streamIds === streamIds) appsModel.setProperty(i, "muted", !appsModel.get(i).muted)
                        }
                        const ids = String(streamIds).split(",")
                        for (let j = 0; j < ids.length; j++) {
                            if (ids[j] !== "") Quickshell.execDetached(["wpctl", "set-mute", ids[j], "toggle"])
                        }
                        audioAppsTimer.restart()
                    }
                    function refreshAudio() { volGetProc.running = true; sinksProc.running = true; audioAppsProc.running = true }
                    function setMasterVolume(pct) {
                        pillCtrl.volPercent = Math.max(0, Math.min(150, Math.round(pct)))
                        volDebounceTimer.restart()
                    }
                    function toggleMasterMute() {
                        muteProc.command = ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]
                        muteProc.running = true
                    }
                    function selectSink(sinkId) { setDefaultSink(sinkId) }
                    function setDefaultSink(sinkId) {
                        sinkProc.command = ["wpctl", "set-default", String(sinkId)]
                        sinkProc.running = true
                    }
                    function refreshBluetooth() { btPowerProc.running = true; btDevProc.running = true }
                    function togglePower() {
                        btPowerSetProc.command = ["bluetoothctl", "power", pillCtrl.btPowered ? "off" : "on"]
                        btPowerSetProc.running = true
                    }
                    function toggleScan() {
                        if (pillCtrl.btScanning) { pillCtrl.btScanning = false; btScanOffProc.running = true }
                        else { pillCtrl.btScanning = true; pillCtrl.btMessage = "Scan..."; btScanProc.running = true }
                    }
                    function pairDevice(mac) {
                        pillCtrl.btMessage = "Pairage..."
                        btPairProc.command = ["bluetoothctl", "pair", mac]
                        btPairProc.running = true
                    }
                    function toggleConnect(mac, connected) {
                        btConnProc.command = ["bluetoothctl", connected ? "disconnect" : "connect", mac]
                        btConnProc.running = true
                    }
                    function removeDevice(mac) {
                        btRemoveProc.command = ["bluetoothctl", "remove", mac]
                        btRemoveProc.running = true
                    }
                    function rebuildDevices() {
                        knownModel.clear(); availModel.clear(); discoveredModel.clear()
                        for (let i = 0; i < _rawDevices.length; i++) {
                            const d = _rawDevices[i]
                            const entry = { mac: d.mac, name: d.name, paired: !!_pairedMacs[d.mac], connected: !!_connectedMacs[d.mac] }
                            if (entry.paired) knownModel.append(entry)
                            else { availModel.append(entry); discoveredModel.append(entry) }
                        }
                    }
                    function selectPlayer(playerName) { pillCtrl.selectedPlayer = playerName; pillCtrl.manualSelection = true; mediaProc.running = false; mediaProc.running = true }
                    function refreshMedia() { mediaListProc.running = true }
                    function _pArg() { return pillCtrl.selectedPlayer ? ["-p", pillCtrl.selectedPlayer] : [] }
                    function mediaPlayPause() { mediaCmdProc.command = ["playerctl"].concat(_pArg(), ["play-pause"]); mediaCmdProc.running = true }
                    function mediaPrev() { mediaCmdProc.command = ["playerctl"].concat(_pArg(), ["previous"]); mediaCmdProc.running = true }
                    function mediaNext() { mediaCmdProc.command = ["playerctl"].concat(_pArg(), ["next"]); mediaCmdProc.running = true }
                    function refreshNetwork() { netProc.running = true }
                    function toggleWifi() {
                        wifiToggleProc.command = ["nmcli", "radio", "wifi", pillCtrl.wifiEnabled ? "off" : "on"]
                        wifiToggleProc.running = true
                    }
                }

                Process {
                    id: volGetProc
                    command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
                    stdout: SplitParser {
                        onRead: function(line) {
                            const m = line.match(/Volume:\s*([0-9.]+)/i)
                            if (m) pillCtrl.volPercent = Math.round(parseFloat(m[1]) * 100)
                            pillCtrl.volMuted = line.indexOf("[MUTED]") !== -1
                        }
                    }
                }
                Process {
                    id: sinksProc
                    property bool inSinks: false
                    property var parsed: []
                    command: ["wpctl", "status"]
                    onStarted: { inSinks = false; parsed = [] }
                    stdout: SplitParser {
                        onRead: function(line) {
                            if (line.indexOf("Sinks:") !== -1) { sinksProc.inSinks = true; return }
                            if (sinksProc.inSinks && (line.indexOf("Sources:") !== -1 || line.indexOf("Filters:") !== -1 || line.indexOf("Streams:") !== -1 || line.trim() === "")) {
                                sinksProc.inSinks = false
                                return
                            }
                            if (sinksProc.inSinks) {
                                const m = line.match(/(\*)?\s*(\d+)\.\s+(.+?)(?:\s+\[vol:.*\])?$/)
                                if (m) sinksProc.parsed.push({ sinkId: parseInt(m[2], 10), name: m[3].trim(), active: m[1] === "*" })
                            }
                        }
                    }
                    onExited: {
                        pillCtrl.sinksModel.clear()
                        for (let i = 0; i < parsed.length; i++) pillCtrl.sinksModel.append(parsed[i])
                    }
                }
                Process { id: volSetProc; onExited: volGetProc.running = true }
                Process { id: muteProc; onExited: volGetProc.running = true }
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
                        pillCtrl.appsModel.clear()
                        for (let i = 0; i < parsed.length; i++) pillCtrl.appsModel.append(parsed[i])
                    }
                }
                Timer { id: audioAppsTimer; interval: 600; repeat: false; onTriggered: pillCtrl.refreshApps() }
                Process { id: sinkProc; onExited: pillCtrl.refreshAudio() }
                Timer {
                    id: volDebounceTimer
                    interval: 80
                    repeat: false
                    onTriggered: {
                        volSetProc.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", pillCtrl.volPercent + "%"]
                        volSetProc.running = true
                    }
                }

                Process {
                    id: btPowerProc
                    command: ["bluetoothctl", "show"]
                    stdout: SplitParser {
                        onRead: function(line) {
                            const m = line.match(/Powered:\s*(yes|no)/i)
                            if (m) pillCtrl.btPowered = (m[1].toLowerCase() === "yes")
                        }
                    }
                }
                Process {
                    id: btDevProc
                    property var list: []
                    command: ["bluetoothctl", "devices"]
                    onStarted: list = []
                    stdout: SplitParser {
                        onRead: function(line) {
                            const m = line.match(/^Device\s+([0-9A-F:]{17})\s+(.+)$/i)
                            if (m) btDevProc.list.push({ mac: m[1].toUpperCase(), name: m[2].trim() })
                        }
                    }
                    onExited: { pillCtrl._rawDevices = list; btPairedProc.running = true }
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
                    onExited: { pillCtrl._pairedMacs = map; btConnListProc.running = true }
                }
                Process {
                    id: btConnListProc
                    property var map: ({})
                    command: ["bluetoothctl", "devices", "Connected"]
                    onStarted: map = ({})
                    stdout: SplitParser {
                        onRead: function(line) {
                            const m = line.match(/^Device\s+([0-9A-F:]{17})\s+/i)
                            if (m) btConnListProc.map[m[1].toUpperCase()] = true
                        }
                    }
                    onExited: { pillCtrl._connectedMacs = map; pillCtrl.rebuildDevices() }
                }
                Process { id: btPowerSetProc; onExited: pillCtrl.refreshBluetooth() }
                Process {
                    id: btScanProc
                    command: ["bluetoothctl", "--timeout", "5", "scan", "on"]
                    stdout: SplitParser { onRead: function(line) { if (line.match(/Device\s+[0-9A-F:]{17}/i)) btDevProc.running = true } }
                    onExited: { pillCtrl.btScanning = false; pillCtrl.btMessage = ""; pillCtrl.refreshBluetooth() }
                }
                Process { id: btScanOffProc; command: ["bluetoothctl", "scan", "off"]; onExited: pillCtrl.refreshBluetooth() }
                Process { id: btPairProc; onExited: { pillCtrl.btMessage = ""; pillCtrl.refreshBluetooth() } }
                Process { id: btConnProc; onExited: pillCtrl.refreshBluetooth() }
                Process { id: btRemoveProc; onExited: pillCtrl.refreshBluetooth() }

                Process {
                    id: mediaListProc
                    command: ["sh", "-c", 'for p in $(playerctl -l 2>/dev/null); do st=$(playerctl -p "$p" status 2>/dev/null || echo Stopped); t=$(playerctl -p "$p" metadata xesam:title 2>/dev/null | head -n1 || true); echo "$p|$st|$t"; done']
                    property var list: []
                    onStarted: list = []
                    stdout: SplitParser {
                        onRead: function(line) {
                            const parts = line.trim().split("|")
                            if (parts.length >= 2 && parts[0] !== "") {
                                const raw = parts[0]
                                const st = parts[1]
                                const title = parts.slice(2).join("|").trim()
                                let lbl = ""
                                if (raw.indexOf("kdeconnect.mpris_") === 0) {
                                    const shortId = raw.slice(17, 21)
                                    lbl = title !== "" ? ("Phone (" + shortId + ") - " + title) : ("Phone (" + shortId + ")")
                                } else {
                                    const base = raw.split(".")[0]
                                    const low = base.toLowerCase()
                                    lbl = (low === "firefox" && (raw.indexOf("zen") !== -1 || false)) ? "Zen" : (low === "firefox" ? "Zen" : (base.charAt(0).toUpperCase() + base.slice(1)))
                                }
                                if (raw.indexOf("kdeconnect.mpris_") !== 0 || title.length > 0) mediaListProc.list.push({ rawName: raw, label: lbl, status: st, hasTitle: title.length > 0 })
                            }
                        }
                    }
                    onExited: {
                        let sigNew = list.map(function(x) { return x.rawName + "::" + x.label }).join("|")
                        let sigOld = []
                        for (let k = 0; k < pillCtrl.playersModel.count; k++) {
                            const it = pillCtrl.playersModel.get(k)
                            sigOld.push(it.rawName + "::" + it.label)
                        }
                        if (sigNew !== sigOld.join("|")) {
                            pillCtrl.playersModel.clear()
                            for (let i = 0; i < list.length; i++) pillCtrl.playersModel.append({ rawName: list[i].rawName, label: list[i].label, status: list[i].status })
                        }
                        if (list.length === 0) {
                            pillCtrl.selectedPlayer = ""
                            pillCtrl.mediaStatus = "Stopped"
                            pillCtrl.mediaTitle = "Aucun media"
                            pillCtrl.mediaArtist = ""
                            pillCtrl.mediaArt = ""
                            return
                        }
                        const playing = list.filter(function(x) { return x.status === "Playing" })
                        const titled = list.filter(function(x) { return x.hasTitle })
                        const cur = list.find(function(x) { return x.rawName === pillCtrl.selectedPlayer })
                        if (!cur) {
                            pillCtrl.manualSelection = false
                            pillCtrl.selectedPlayer = playing.length > 0 ? playing[0].rawName : (titled.length > 0 ? titled[0].rawName : list[0].rawName)
                        } else if (!pillCtrl.manualSelection && playing.length > 0 && cur.status !== "Playing") {
                            pillCtrl.selectedPlayer = playing[0].rawName
                        } else if (!pillCtrl.manualSelection && !cur.hasTitle) {
                            pillCtrl.selectedPlayer = titled.length > 0 ? titled[0].rawName : list[0].rawName
                        }
                        mediaProc.running = true
                    }
                }
                Process {
                    id: mediaProc
                    command: ["sh", "-c", 'P="$1"; [ -z "$P" ] && exit 0; playerctl -p "$P" status 2>/dev/null || echo Stopped; playerctl -p "$P" metadata xesam:title 2>/dev/null || true; playerctl -p "$P" metadata xesam:artist 2>/dev/null || true; playerctl -p "$P" metadata mpris:artUrl 2>/dev/null || true', "sh", pillCtrl.selectedPlayer]
                    property int idx: 0
                    onStarted: { idx = 0; pillCtrl.mediaTitle = "Aucun media"; pillCtrl.mediaArtist = "" }
                    stdout: SplitParser {
                        onRead: function(line) {
                            const val = line.trim()
                            if (mediaProc.idx === 0) pillCtrl.mediaStatus = val || "Stopped"
                            else if (mediaProc.idx === 1) pillCtrl.mediaTitle = val || "Aucun media"
                            else if (mediaProc.idx === 2) pillCtrl.mediaArtist = val
                            else if (mediaProc.idx === 3) { if (pillCtrl.mediaArt !== val) pillCtrl.mediaArt = val }
                            mediaProc.idx += 1
                        }
                    }
                }
                Process { id: mediaCmdProc; onExited: mediaTimer.restart() }
                Timer { id: mediaTimer; interval: 250; repeat: false; onTriggered: pillCtrl.refreshMedia() }

                Process {
                    id: netProc
                    command: ["sh", "-c", "nmcli radio wifi 2>/dev/null || echo enabled; nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev status 2>/dev/null | grep ':connected:' | head -n1 || true; ip -4 -o addr show scope global 2>/dev/null | awk '{print $4}' | head -n1 || true"]
                    property int idx: 0
                    property string dev: ""
                    onStarted: { idx = 0; dev = "" }
                    stdout: SplitParser {
                        onRead: function(line) {
                            if (netProc.idx === 0) pillCtrl.wifiEnabled = (line.trim() !== "disabled")
                            else if (netProc.idx === 1) {
                                const p = line.trim().split(":")
                                if (p.length >= 4 && p[0] !== "") { pillCtrl.netStatus = p[3] || p[0]; netProc.dev = p[0] + " (" + p[1] + ")" }
                                else { pillCtrl.netStatus = pillCtrl.wifiEnabled ? "Deconnecte" : "Wi-Fi off"; netProc.dev = "" }
                            } else if (netProc.idx === 2) {
                                const ip = line.trim()
                                pillCtrl.netDetails = netProc.dev ? (netProc.dev + (ip ? " - " + ip : "")) : ip
                            }
                            netProc.idx += 1
                        }
                    }
                }
                Process { id: wifiToggleProc; onExited: netTimer.restart() }
                Timer { id: netTimer; interval: 350; repeat: false; onTriggered: pillCtrl.refreshNetwork() }

                onVisibleChanged: {
                    if (visible) { pillCtrl.activeTab = ""; pillCtrl.refreshAll() }
                    else pillCtrl.activeTab = ""
                }

                ColumnLayout {
                    id: ctrlCol
                    width: parent.width
                    spacing: 10

                    RowLayout {
                        id: tabsRow
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: [
                                { id: "vol", label: "Audio" },
                                { id: "bt", label: "BT" },
                                { id: "media", label: "Média" },
                                { id: "net", label: "Réseau" }
                            ]

                            Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                height: 30
                                radius: 6
                                color: pillCtrl.activeTab === modelData.id ? ctrlOverlayWindow.pal.accent : ctrlOverlayWindow.pal.chip

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: pillCtrl.activeTab === modelData.id ? ctrlOverlayWindow.pal.surface : ctrlOverlayWindow.pal.text
                                    font.pixelSize: 13
                                    font.bold: pillCtrl.activeTab === modelData.id
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: pillCtrl.toggleTab(modelData.id)
                                }
                            }
                        }
                    }

                    VolumeMenu {
                        visible: pillCtrl.activeTab === "vol"
                        palette: ctrlOverlayWindow.pal
                        ctrl: pillCtrl
                    }

                    BluetoothMenu {
                        visible: pillCtrl.activeTab === "bt"
                        palette: ctrlOverlayWindow.pal
                        ctrl: pillCtrl
                    }

                    MediaPanel {
                        visible: pillCtrl.activeTab === "media"
                        palette: ctrlOverlayWindow.pal
                        ctrl: pillCtrl
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        visible: pillCtrl.activeTab === "net"

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Réseau : " + pillCtrl.netStatus
                                color: ctrlOverlayWindow.pal.text
                                font.pixelSize: 13
                                Layout.fillWidth: true
                            }
                            Rectangle {
                                width: 78
                                height: 26
                                radius: 6
                                color: ctrlOverlayWindow.pal.chip
                                Text {
                                    anchors.centerIn: parent
                                    text: pillCtrl.wifiEnabled ? "Wi-Fi Off" : "Wi-Fi On"
                                    color: ctrlOverlayWindow.pal.text
                                    font.pixelSize: 12
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: pillCtrl.toggleWifi()
                                }
                            }
                        }

                        Text {
                            text: pillCtrl.netDetails || "Aucune interface active"
                            color: ctrlOverlayWindow.pal.muted
                            font.pixelSize: 12
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }
                }
            }
        }
    }
}
