// CyberDeck OS desktop Bluetooth state, for the Bluetooth panel (BluetoothPanel.qml): BlueZ
// through Quickshell's Bluetooth module (D-Bus). Pairing codes come from cyberdeck-bluetooth-agent,
// which asks through IPC (`bluetooth prompt`) and gets the answer back over D-Bus.
// Nearby devices are searched for only while the panel is open.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

Singleton {
    id: bt

    readonly property bool active: Popups.bluetoothOpen
    signal opened()

    function g(cp) { return String.fromCodePoint(cp); }
    readonly property string gBt: g(0xF294)
    readonly property string gEye: g(0xF06E)
    readonly property string gRefresh: g(0xF021)
    readonly property string gCog: g(0xF013)
    readonly property string gBattery: g(0xF240)
    readonly property string gKey: g(0xF084)

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool present: adapter !== null
    readonly property bool on: present && adapter.enabled
    readonly property bool blocked: present && adapter.state === BluetoothAdapterState.Blocked
    readonly property bool switching: present && (adapter.state === BluetoothAdapterState.Enabling
                                                  || adapter.state === BluetoothAdapterState.Disabling)
    readonly property bool scanning: on && adapter.discovering

    function name(d) { return d ? (d.name || d.deviceName || d.address) : ""; }
    // a real name, not just the address that unnamed (mostly low-energy) gadgets show
    function named(d) {
        const n = d.name || d.deviceName || "";
        return n !== "" && n.replace(/[-:]/g, "").toLowerCase() !== d.address.replace(/:/g, "").toLowerCase();
    }
    readonly property var devices: on ? adapter.devices.values : []
    readonly property var mine: devices.filter(d => d.paired || d.bonded)
        .sort((a, b) => (b.connected - a.connected) || name(a).localeCompare(name(b)))
    readonly property var nearby: devices.filter(d => !d.paired && !d.bonded && named(d))
        .sort((a, b) => name(a).localeCompare(name(b)))
    readonly property int unnamed: devices.filter(d => !d.paired && !d.bonded && !named(d)).length
    readonly property int connectedCount: mine.filter(d => d.connected).length

    function glyph(d) {
        const i = d ? (d.icon || "") : "";
        if (/headset|headphone/.test(i)) return g(0xF025);
        if (/audio|speaker/.test(i)) return g(0xF028);
        if (/keyboard/.test(i)) return g(0xF11C);
        if (/mouse|tablet/.test(i)) return g(0xF245);
        if (/gaming|joystick/.test(i)) return g(0xF11B);
        if (/phone/.test(i)) return g(0xF10B);
        if (/computer/.test(i)) return g(0xF109);
        if (/video|display/.test(i)) return g(0xF26C);
        return gBt;
    }

    // ---------------------------------------------------------------- power, visibility, search
    function setPower(want) {
        if (!present) return;
        if (want && blocked) { rfkill.running = true; return; }      // airplane mode was on
        adapter.enabled = want;
    }
    Process {
        id: rfkill
        command: ["rfkill", "unblock", "bluetooth"]
        onExited: if (bt.adapter) bt.adapter.enabled = true
    }
    function setVisible(want) { if (on) adapter.discoverable = want; }
    function search(want) { if (on && adapter.discovering !== want) adapter.discovering = want; }
    function rescan() { if (!on) return; adapter.discovering = false; restart.restart(); }
    Timer { id: restart; interval: 400; onTriggered: bt.search(bt.active) }
    onActiveChanged: {
        if (active) { expanded = ""; errors = ({}); search(true); opened(); }
        else { search(false); if (present && adapter.discoverable) adapter.discoverable = false; }
    }
    onOnChanged: if (on && active) search(true)

    // ---------------------------------------------------------------- devices
    property string expanded: ""        // the open row (an address)
    property string pending: ""         // the device being paired / connected
    property var errors: ({})
    function setError(addr, msg) {
        const e = Object.assign({}, errors);
        if (msg) e[addr] = msg; else delete e[addr];
        errors = e;
    }
    function connectTo(d) { setError(d.address, ""); pending = d.address; d.connect(); }
    function disconnectFrom(d) { d.disconnect(); expanded = ""; }
    function pair(d) { setError(d.address, ""); pending = d.address; d.pair(); }
    function forget(d) { setError(d.address, ""); expanded = ""; d.forget(); }
    // called by the device rows when something finishes
    function paired(d) {
        if (pending !== d.address) return;
        d.trusted = true;                                          // so it can reconnect by itself
        d.connect();
    }
    function finished(d, ok, msg) {
        if (pending !== d.address) return;
        pending = "";
        if (ok) { expanded = ""; setError(d.address, ""); }
        else { setError(d.address, msg); expanded = d.address; }
    }

    // ---------------------------------------------------------------- pairing codes
    // kind: "confirm" (does this code match?), "pin" / "passkey" (type the code shown on the
    // device), "display" (type this code on the device), "authorize" (allow this device?)
    property var prompt: null
    function ask(kind, who, value) {
        prompt = { kind: kind, name: who, value: value };
        Popups.bluetoothOpen = true;
    }
    function cancelled() { prompt = null; }
    function answer(ok, value) {
        if (prompt === null) return;
        if (prompt.kind !== "display")
            Quickshell.execDetached(["busctl", "--user", "call", "org.cyberdeck.BluetoothAgent",
                                     "/org/cyberdeck/BluetoothAgent", "org.cyberdeck.BluetoothAgent",
                                     "Answer", "bs", ok ? "true" : "false", value || ""]);
        prompt = null;
    }

    function advanced() { Quickshell.execDetached(["blueman-manager"]); Popups.bluetoothOpen = false; }
}
