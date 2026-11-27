// CyberDeck OS desktop network state, for the network panel (NetworkPanel.qml).
// NetworkManager through Quickshell's Networking module (D-Bus): a Wi-Fi password goes straight
// to NetworkManager, and nothing here logs or keeps it. nmcli is used only for the IP address,
// a rescan, and hidden networks (which a scan can't see). Nothing polls: it reads when the panel
// opens and when NetworkManager reports a change.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

Singleton {
    id: net

    readonly property bool active: Popups.networkOpen

    // ---------------------------------------------------------------- glyphs (Nerd Font)
    function g(cp) { return String.fromCodePoint(cp); }
    readonly property string gWifi: g(0xF1EB)
    readonly property string gWired: g(0xF0200)
    readonly property string gPlane: g(0xF072)
    readonly property string gLock: g(0xF023)
    readonly property string gRefresh: g(0xF021)
    readonly property string gCog: g(0xF013)
    readonly property string gEye: g(0xF06E)
    readonly property string gEyeOff: g(0xF070)
    readonly property string gHidden: g(0xF21B)
    readonly property string gChevron: g(0xF054)

    // ---------------------------------------------------------------- devices
    readonly property var devices: Networking.devices.values
    // the Wi-Fi card in use (one running a hotspot is skipped)
    readonly property var wifi: {
        let first = null;
        for (const d of devices) {
            if (d.type !== DeviceType.Wifi || d.mode === WifiDeviceMode.AccessPoint) continue;
            if (d.connected) return d;
            if (!first) first = d;
        }
        return first;
    }
    readonly property var wired: {
        let first = null;
        for (const d of devices) {
            if (d.type !== DeviceType.Wired) continue;
            if (d.connected) return d;
            if (!first) first = d;
        }
        return first;
    }
    readonly property bool wifiOn: Networking.wifiEnabled && Networking.wifiHardwareEnabled
    function setWifi(on) { Networking.wifiEnabled = on; }

    function level(n) { const s = n ? n.signalStrength : 0; return s > 1 ? s / 100 : s; }
    function secured(n) { return n !== null && n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Owe; }
    function enterprise(n) {
        return n !== null && [WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.Wpa3SuiteB192,
                              WifiSecurityType.Leap, WifiSecurityType.DynamicWep].includes(n.security);
    }
    function busy(n) {
        return n !== null && (n.state === ConnectionState.Connecting || n.state === ConnectionState.Disconnecting);
    }
    function disconnecting(n) { return n !== null && n.state === ConnectionState.Disconnecting; }

    readonly property var networks: wifi && wifiOn ? wifi.networks.values.filter(n => n.name !== "") : []
    readonly property var current: networks.find(n => n.connected) || null
    // the rest: saved ones first, then by signal (in steps, so the list doesn't jump about)
    readonly property var others: networks.filter(n => !n.connected).sort((a, b) =>
        (b.known - a.known) || (Math.round(level(b) * 4) - Math.round(level(a) * 4)) || a.name.localeCompare(b.name))

    // ---------------------------------------------------------------- what the user is doing
    property string expanded: ""        // the open row (a network's name), "#hidden" for a hidden network
    property string pending: ""         // the network being connected to
    property var errors: ({})           // network name -> what went wrong
    property var askPassword: ({})      // saved networks whose password was refused: ask again
    signal opened()

    function setError(name, msg) {
        const e = Object.assign({}, errors);
        if (msg) e[name] = msg; else delete e[name];
        errors = e;
    }
    function failText(reason) {
        switch (reason) {
        case ConnectionFailReason.NoSecrets: return "Wrong password";
        case ConnectionFailReason.WifiAuthTimeout: return "No answer: check the password, or move closer";
        case ConnectionFailReason.WifiNetworkLost: return "Out of range";
        default: return "Couldn't connect";
        }
    }
    function connectTo(n, password) {
        setError(n.name, "");
        pending = n.name;
        pendingTimeout.restart();
        if (password !== undefined && password !== "") n.connectWithPsk(password);
        else n.connect();
    }
    function failed(n, reason) {
        if (pending === n.name) pending = "";
        setError(n.name, failText(reason));
        if (reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout) {
            const a = Object.assign({}, askPassword); a[n.name] = true; askPassword = a;
        }
        expanded = n.name;
    }
    function forget(n) { setError(n.name, ""); n.forget(); expanded = ""; }
    // NetworkManager answers a connect with success or connectionFailed; this only clears a
    // spinner if neither ever comes
    Timer { id: pendingTimeout; interval: 60000; onTriggered: net.pending = "" }
    onCurrentChanged: if (current && current.name === pending) {
        const a = Object.assign({}, askPassword); delete a[current.name]; askPassword = a;
        pending = ""; expanded = ""; setError(current.name, "");
    }
    function advanced() { Quickshell.execDetached(["nm-connection-editor"]); Popups.networkOpen = false; }

    // ---------------------------------------------------------------- IP addresses
    // read when the panel opens and when a connection comes or goes
    property var ips: ({})
    Process {
        id: ipProc
        command: ["sh", "-c", "for d; do printf '%s\\t' \"$d\"; nmcli -g IP4.ADDRESS device show \"$d\" 2>/dev/null | head -n1 | cut -d/ -f1; done",
                  "sh"].concat([net.wifi ? net.wifi.name : "", net.wired ? net.wired.name : ""].filter(x => x !== ""))
        stdout: StdioCollector {
            onStreamFinished: {
                const m = {};
                for (const l of text.split("\n")) {
                    const p = l.split("\t");
                    if (p.length === 2 && p[1].trim() !== "") m[p[0]] = p[1].trim();
                }
                net.ips = m;
            }
        }
    }
    function refreshIps() { if (active) { ipProc.running = false; ipProc.running = true; } }
    Timer { id: ipLater; interval: 2000; onTriggered: net.refreshIps() }
    readonly property string linkSig: (wifi ? wifi.name + wifi.connected : "") + (wired ? wired.name + wired.connected : "")
                                      + (current ? current.name : "")
    onLinkSigChanged: { refreshIps(); ipLater.restart(); }

    // ---------------------------------------------------------------- scanning
    // a real scan: nmcli returns once NetworkManager has heard back from the networks around
    Process {
        id: scanProc
        command: ["nmcli", "device", "wifi", "list", "--rescan", "yes", "ifname", net.wifi ? net.wifi.name : "none"]
        stdout: StdioCollector {}
    }
    readonly property bool scanning: scanProc.running
    function rescan() { if (wifi && wifiOn && !scanProc.running) scanProc.running = true; }

    // ---------------------------------------------------------------- airplane mode
    // every radio (Wi-Fi, Bluetooth, mobile) off through rfkill; shown only if there are radios
    property bool hasRadios: false
    property bool airplane: false
    Process {
        id: rfRead
        command: ["rfkill", "-n", "-o", "SOFT"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n").map(s => s.trim()).filter(s => s !== "");
                net.hasRadios = l.length > 0;
                net.airplane = l.length > 0 && l.every(s => s === "blocked");
            }
        }
    }
    Process {
        id: rfSet
        onExited: { rfRead.running = true; rfLater.restart(); }
    }
    Timer { id: rfLater; interval: 1500; onTriggered: rfRead.running = true }
    function setAirplane(on) {
        airplane = on;                                   // the switch moves now; rfkill confirms
        rfSet.command = ["rfkill", on ? "block" : "unblock", "all"];
        rfSet.running = true;
    }

    // ---------------------------------------------------------------- Ethernet
    // connect brings up the best saved profile for the port
    Process { id: wiredUp; command: ["nmcli", "device", "connect", net.wired ? net.wired.name : "none"] }
    function wiredConnect() { wiredUp.running = true; }
    function wiredDisconnect() { if (wired) wired.disconnect(); }

    // ---------------------------------------------------------------- hidden networks
    property string hiddenError: ""
    Process {
        id: hiddenProc
        property string ssid: ""
        stderr: StdioCollector { id: hiddenErr }
        onExited: code => {
            hiddenProc.command = [];                     // nothing keeps the password around
            net.pending = "";
            if (code === 0) { net.expanded = ""; net.hiddenError = ""; return; }
            const t = hiddenErr.text;
            net.hiddenError = /secrets were required|password/i.test(t) ? "Wrong password"
                            : /no network with ssid|not found|timeout|timed out/i.test(t) ? "Couldn't find “" + hiddenProc.ssid + "”"
                            : "Couldn't connect";
        }
    }
    function connectHidden(ssid, password) {
        if (!wifi || ssid === "" || hiddenProc.running) return;
        hiddenError = "";
        pending = "#hidden";
        hiddenProc.ssid = ssid;
        hiddenProc.command = ["nmcli", "device", "wifi", "connect", ssid, "ifname", wifi.name, "hidden", "yes"]
                             .concat(password !== "" ? ["password", password] : []);
        hiddenProc.running = true;
    }

    // ---------------------------------------------------------------- open / close
    onActiveChanged: {
        if (active) {
            expanded = ""; errors = ({}); askPassword = ({}); hiddenError = "";
            if (wifi) wifi.scannerEnabled = true;       // NetworkManager keeps the list fresh while open
            rfRead.running = true;
            refreshIps();
            rescan();
            opened();
        } else if (wifi) {
            wifi.scannerEnabled = false;
        }
    }
    onWifiChanged: if (wifi && active) wifi.scannerEnabled = true
}
