import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root
    property bool expanded: true
    property bool editing: false
    property bool online: false
    property bool polling: false
    property int kelvin: 6500
    property var tabs: []
    property var windows: []
    property int paneCount: new Set(tabs.map(t => t.windowId)).size
    property var status: ({})
    property string section: ""
    property string pendingPower: ""
    property var pins: [
        {name:"Gmail", icon:"✉", url:"https://mail.google.com/", matches:[["mail.google.com","/"]]},
        {name:"WhatsApp", icon:"◉", url:"https://web.whatsapp.com/", matches:[["web.whatsapp.com","/"]]},
        {name:"Instagram", icon:"◎", url:"https://www.instagram.com/direct/inbox/", matches:[["www.instagram.com","/direct"],["instagram.com","/direct"]]},
        {name:"Discord", icon:"♧", url:"https://discord.com/channels/@me", matches:[["discord.com","/channels"]]}
    ]
    property var apps: [["Fichiers","pcmanfm"],["Bluetooth","blueman-manager"],["Terminal","vanta-foot"],["VS Code","code"],["Godot","vanta-app-godot4"],["Blender","vanta-app-blender"],["Kdenlive","vanta-app-kdenlive"],["OBS","vanta-app-obs"],["GIMP","vanta-app-gimp"],["Krita","vanta-app-krita"],["Audacity","vanta-app-audacity"],["Inkscape","vanta-app-inkscape"],["Waydroid","vanta-waydroid"],["Steam","vanta-app-steam"],["Lutris","vanta-app-lutris"]]
    function run(args) { Quickshell.execDetached(["env", "-u", "VANTA_UI_TOKEN"].concat(args)) }
    function isChrome(w) { return /^(google-chrome|google-chrome-stable)$/i.test(w.class || "") && !w.floating }
    function windowAction(op, address) {
        if (!/^0x[0-9a-f]+$/i.test(address || "")) return
        const call = op === "focus" ? "hl.dsp.focus" : "hl.dsp.window.close"
        run(["hyprctl", "eval", 'hl.dispatch(' + call + '({window="address:' + address + '"}))'])
    }
    function focusChrome() {
        if (online && tabs.length) request("/ui/command", "POST", {op:"focus_browser"}, function(x) {})
        else if (!windows.some(isChrome)) run(["vanta-chrome"])
    }
    function request(path, method, data, done) {
        const x = new XMLHttpRequest()
        x.open(method, "http://127.0.0.1:9999" + path)
        x.setRequestHeader("X-Vanta-UI", Quickshell.env("VANTA_UI_TOKEN"))
        if (method === "POST") x.setRequestHeader("Content-Type", "application/json")
        x.onreadystatechange = function() { if (x.readyState === XMLHttpRequest.DONE) done(x) }
        x.send(data === null ? null : JSON.stringify(data))
    }
    function refreshTabs() {
        if (polling) return
        polling = true
        request("/ui/state", "GET", null, function(x) {
            polling = false
            try {
                if (x.status !== 200) throw Error("bridge")
                const s = JSON.parse(x.responseText)
                online = s.online
                if (JSON.stringify(tabs) !== JSON.stringify(s.tabs)) tabs = s.tabs
                const active = tabs.find(t => t.active)
                if (active && !editing && !address.activeFocus) address.text = active.url || ""
            } catch(e) { online = false }
        })
    }
    function send(op, data) {
        editing = false
        address.focus = false
        const payload = Object.assign({op:op}, data || {})
        request("/ui/command", "POST", payload, function(x) { if (x.status !== 200) online = false })
        // Chrome focuses the correct target window after the asynchronous command.
        if (!online && !windows.some(isChrome)) run(["vanta-chrome"])
    }
    function navigate(value) {
        let t = value.trim()
        if (!t) t = "chrome://newtab/"
        else if (!/^(https?:\/\/|chrome:\/\/)/i.test(t)) {
            t = /^[^\s/]+\.[^\s/]+(?:\/\S*)?$/.test(t) ? "https://" + t : "https://www.google.com/search?q=" + encodeURIComponent(t)
        }
        send("navigate_active", {url:t})
    }
    function matches(tab, pin) {
        const m = /^(?:https?):\/\/([^/:?#]+)([^?#]*)/i.exec(tab.url || "")
        return !!m && pin.matches.some(pair => m[1].toLowerCase() === pair[0] && (m[2] || "/").startsWith(pair[1]))
    }
    function pinTab(pin) { return tabs.find(t => matches(t, pin)) }
    function focusAddress() { expanded = true; editing = true; address.forceActiveFocus(); address.selectAll() }
    function toggle() { expanded = !expanded; editing = false; address.focus = false; if (!expanded) section = "" }
    function night(k) { kelvin = k; run(k === 6500 ? ["hyprctl","hyprsunset","identity"] : ["hyprctl","hyprsunset","temperature",String(k)]) }
    function openSection(s) { expanded = true; section = section === s ? "" : s; pendingPower = "" }
    function record() {
        if (recorder.running) recorder.signal(2)
        else recorder.running = true
    }
    function power(action) {
        if (pendingPower !== action) { pendingPower = action; return }
        pendingPower = ""
        run(action === "hibernate" ? ["vanta-hibernate"] : ["systemctl",action])
    }
    Process { id: bridge; command: ["vanta-browser-bridge"]; running: true }
    Process {
        id: windowPoll
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector { onStreamFinished: { try { const v = JSON.parse(text); if (JSON.stringify(v) !== JSON.stringify(root.windows)) root.windows = v } catch(e) {} } }
    }
    Process {
        id: statusPoll
        command: ["vanta-status"]
        stdout: StdioCollector { onStreamFinished: { try { root.status = JSON.parse(text) } catch(e) {} } }
    }
    Process { id: recorder; command: ["vanta-record"] }
    Timer { interval: 500; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refreshTabs() }
    Timer { interval: 800; running: true; repeat: true; triggeredOnStart: true; onTriggered: { if (!windowPoll.running) windowPoll.running = true } }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { if (!statusPoll.running) statusPoll.running = true } }
    IpcHandler {
        target: "vanta"
        function toggle(): void { root.toggle() }
        function url(): void { root.focusAddress() }
        function pane(): void { root.send("new_pane") }
        function merge(): void { root.send("merge_panes") }
        function night(): void { root.night(root.kelvin === 6500 ? 3000 : 6500) }
    }
    component Chip: Button {
        id: chip
        property bool selected: false
        property string tip: text
        implicitHeight: 29
        font.pixelSize: 12
        padding: 4
        background: Rectangle { radius: 5; color: chip.down || chip.hovered ? "#27272f" : chip.selected ? "#202529" : "#141418"; border.color: chip.selected ? "#22c55e" : "#27272f" }
        contentItem: Text { text: chip.text; color: "#f4f4f6"; font: chip.font; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
        ToolTip.visible: hovered && tip !== ""
        ToolTip.text: tip
        ToolTip.delay: 450
    }
    PanelWindow {
        id: panel
        anchors { left: true; top: true; bottom: true }
        implicitWidth: root.expanded ? 210 : 52
        exclusiveZone: implicitWidth
        color: "#0b0b0e"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: root.editing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 4
            spacing: 3
            GridLayout {
                Layout.fillWidth: true
                columns: root.expanded ? 5 : 1
                rowSpacing: 2; columnSpacing: 2
                Repeater {
                    model: [["←","go_back"],["→","go_forward"],["↻","reload"],["+","create_tab"]]
                    delegate: Chip { required property var modelData; Layout.fillWidth: true; text: modelData[0]; onClicked: root.send(modelData[1]) }
                }
                Chip { Layout.fillWidth: true; text: root.expanded ? "«" : "»"; onClicked: root.toggle() }
            }
            RowLayout {
                Layout.fillWidth: true
                visible: root.expanded
                Chip { Layout.fillWidth: true; text: "⊞ Nouveau panneau"; tip: "Ouvrir une nouvelle page en mosaïque"; onClicked: root.send("new_pane") }
                Chip { Layout.preferredWidth: 30; text: "⊟"; enabled: root.paneCount > 1; tip: "Regrouper les onglets Chrome"; onClicked: root.send("merge_panes") }
            }
            TextField {
                id: address
                visible: root.expanded
                Layout.fillWidth: true
                placeholderText: "URL / Recherche"
                color: "#f4f4f6"; placeholderTextColor: "#a1a1aa"; font.pixelSize: 12
                background: Rectangle { color: "#141418"; border.color: "#27272f"; radius: 5 }
                onActiveFocusChanged: if (activeFocus) root.editing = true
                onAccepted: root.navigate(text)
                Keys.onEscapePressed: { root.editing = false; focus = false; root.focusChrome() }
            }
            Chip { visible: !root.expanded; Layout.fillWidth: true; text: "⌕"; onClicked: root.focusAddress() }
            Repeater {
                model: root.pins
                delegate: Chip {
                    required property var modelData
                    Layout.fillWidth: true
                    text: root.expanded ? modelData.icon + " " + modelData.name : modelData.icon
                    tip: modelData.name
                    selected: !!root.pinTab(modelData) && root.pinTab(modelData).active
                    onClicked: root.send("focus_or_open_pinned", {url:modelData.url, matches:modelData.matches})
                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: {
                            const tab = root.pinTab(modelData)
                            if (tab) root.send("split_tab", {id:tab.id})
                            else root.send("new_pane", {url:modelData.url})
                        }
                    }
                }
            }
            ScrollView {
                id: tabScroll
                Layout.fillHeight: true; Layout.fillWidth: true
                contentWidth: availableWidth
                clip: true
                ColumnLayout {
                    width: tabScroll.availableWidth
                    spacing: 3
                    Text { visible: !root.online; Layout.fillWidth: true; text: root.expanded ? "Bridge hors ligne" : "⚠"; color: "#fbbf24"; font.pixelSize: 11 }
                    Repeater {
                        model: root.tabs.filter(t => !root.pins.some(p => root.matches(t,p)))
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true; spacing: 2
                            Chip {
                                Layout.fillWidth: true; Layout.minimumWidth: 0
                                text: (modelData.paneActive ? "▪ " : "") + (root.expanded ? (modelData.title || "Nouvel onglet") : (modelData.title || "?").slice(0,2))
                                tip: modelData.title || modelData.url || ""; selected: !!modelData.active
                                opacity: modelData.discarded ? 0.55 : 1
                                onClicked: root.send("activate_tab", {id:modelData.id})
                                TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: root.send("close_tab", {id:modelData.id}) }
                                TapHandler { acceptedButtons: Qt.RightButton; onTapped: root.send("split_tab", {id:modelData.id}) }
                            }
                            Chip { visible: root.expanded; Layout.preferredWidth: 26; text: "▥"; tip: "Afficher cet onglet dans un panneau séparé"; onClicked: root.send("split_tab", {id:modelData.id}) }
                            Chip { visible: root.expanded; Layout.preferredWidth: 26; text: "×"; onClicked: root.send("close_tab", {id:modelData.id}) }
                        }
                    }
                    Rectangle { Layout.fillWidth: true; height: 1; color: "#27272f" }
                    Repeater {
                        model: root.windows.filter(w => !root.isChrome(w))
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true; spacing: 2
                            Chip { Layout.fillWidth: true; Layout.minimumWidth: 0; text: root.expanded ? (modelData.title || modelData.class || "?") : (modelData.title || modelData.class || "?").slice(0,2); tip: modelData.title || ""; onClicked: root.windowAction("focus", modelData.address) }
                            Chip { visible: root.expanded; Layout.preferredWidth: 26; text: "×"; onClicked: root.windowAction("close", modelData.address) }
                        }
                    }
                }
            }
            ScrollView {
                id: sectionScroll
                visible: root.expanded && root.section !== ""
                Layout.fillWidth: true; Layout.preferredHeight: Math.min(230, sectionContent.implicitHeight + 4)
                contentWidth: availableWidth; clip: true
                ColumnLayout {
                    id: sectionContent
                    width: sectionScroll.availableWidth; spacing: 3
                    Repeater { model: root.section === "apps" ? root.apps : []; delegate: Chip { required property var modelData; Layout.fillWidth: true; text: modelData[0]; onClicked: root.run([modelData[1]]) } }
                    Repeater { model: root.section === "temperature" ? [6500,4000,3000,2400] : []; delegate: Chip { required property int modelData; Layout.fillWidth: true; text: modelData + " K"; selected: root.kelvin === modelData; onClicked: root.night(modelData) } }
                    Slider { visible: root.section === "temperature"; Layout.fillWidth: true; from: 2000; to: 6500; stepSize: 100; value: root.kelvin; onMoved: root.night(Math.round(value)) }
                    Repeater { model: root.section === "power" ? [["Silencieux","power-saver"],["Normal","balanced"],["Performance","performance"]] : []; delegate: Chip { required property var modelData; Layout.fillWidth: true; text: modelData[0]; selected: root.status.profile === modelData[1]; onClicked: root.run(["vanta-power","set",modelData[1]]) } }
                    Text { visible: root.section === "power"; Layout.fillWidth: true; color: "#a1a1aa"; wrapMode: Text.Wrap; text: "Temp: " + (root.status.temp || "?") + " m°C\nVentilateur: " + (root.status.fan || "?") + " RPM\nCPU: " + (root.status.freq || "?") + " kHz\nBatterie: " + (root.status.watts || "?") + " µW"; font.pixelSize: 11 }
                    Repeater { model: root.section === "capture" ? [["Écran complet","full"],["Zone","area"]] : []; delegate: Chip { required property var modelData; Layout.fillWidth: true; text: modelData[0]; onClicked: root.run(["vanta-shot",modelData[1]]) } }
                    Chip { visible: root.section === "capture"; Layout.fillWidth: true; text: recorder.running ? "Arrêter REC" : "Démarrer REC"; onClicked: root.record() }
                    Repeater { model: root.section === "network" ? [{label:"Wi-Fi (nmtui)",cmd:["foot","nmtui"]},{label:"Tailscale ON",cmd:["tailscale","up"]},{label:"Tailscale OFF",cmd:["tailscale","down"]},{label:"Remonter Drive",cmd:["systemctl","--user","restart","rclone-drive.service"]}] : []; delegate: Chip { required property var modelData; Layout.fillWidth: true; text: modelData.label; onClicked: root.run(modelData.cmd) } }
                    Text { visible: root.section === "network"; Layout.fillWidth: true; color: "#a1a1aa"; font.pixelSize: 11; wrapMode: Text.Wrap; text: "Tailscale: " + (root.status.ip || "OFF") + "\nSSH: " + (root.status.ssh || "?") + "\nDrive: " + (root.status.drive ? "monté" : "non monté") }
                    Chip { visible: root.section === "audio"; Layout.fillWidth: true; text: root.status.muted ? "Réactiver le son" : "Muet"; onClicked: root.run(["wpctl","set-mute","@DEFAULT_AUDIO_SINK@","toggle"]) }
                    Text { visible: root.section === "audio"; color: "#f4f4f6"; text: "Volume" }
                    Slider { visible: root.section === "audio"; Layout.fillWidth: true; from: 0; to: 100; value: root.status.volume || 0; onPressedChanged: if (!pressed) root.run(["wpctl","set-volume","@DEFAULT_AUDIO_SINK@",Math.round(value)+"%"]); onMoved: if (!pressed) root.run(["wpctl","set-volume","@DEFAULT_AUDIO_SINK@",Math.round(value)+"%"]) }
                    Text { visible: root.section === "audio"; color: "#f4f4f6"; text: "Luminosité" }
                    Slider { visible: root.section === "audio"; Layout.fillWidth: true; from: 5; to: 100; value: root.status.brightness || 5; onPressedChanged: if (!pressed) root.run(["brightnessctl","set",Math.round(value)+"%"]); onMoved: if (!pressed) root.run(["brightnessctl","set",Math.round(value)+"%"]) }
                    Repeater { model: root.section === "shutdown" ? [["Hiberner","hibernate"],["Redémarrer","reboot"],["Éteindre","poweroff"]] : []; delegate: Chip { required property var modelData; Layout.fillWidth: true; text: root.pendingPower === modelData[1] ? "Confirmer ?" : modelData[0]; onClicked: root.power(modelData[1]) } }
                }
            }
            Chip { Layout.fillWidth: true; text: root.expanded ? "▦ Applications" : "▦"; onClicked: root.openSection("apps") }
            Chip { Layout.fillWidth: true; text: root.expanded ? "☾ Écran jaune" : "☾"; selected: root.kelvin !== 6500; onClicked: root.night(root.kelvin === 6500 ? 3000 : 6500) }
            Chip { Layout.fillWidth: true; text: root.expanded ? "◐ Température" : "◐"; onClicked: root.openSection("temperature") }
            Chip { Layout.fillWidth: true; text: ({"power-saver":"SIL","balanced":"NOR","performance":"PRF"})[root.status.profile] || "Énergie ?"; onClicked: root.openSection("power") }
            Chip { Layout.fillWidth: true; text: recorder.running ? "● REC" : root.expanded ? "◉ Capture" : "◉"; selected: recorder.running; onClicked: root.openSection("capture") }
            Chip { Layout.fillWidth: true; text: root.expanded ? "⌁ Réseau" : "⌁"; onClicked: root.openSection("network") }
            Chip { Layout.fillWidth: true; text: root.expanded ? "♪ Audio" : "♪"; onClicked: root.openSection("audio") }
            Chip { Layout.fillWidth: true; text: "⏻ " + (root.status.battery || "?"); tip: root.status.batteryStatus || "Batterie"; onClicked: root.openSection("shutdown") }
            Text { Layout.alignment: Qt.AlignHCenter; text: root.status.clock || "--:--"; color: "#f4f4f6"; font.pixelSize: 13 }
        }
    }
}
