// Volume, network, Bluetooth, battery, notifications and power in one row. Volume, network and
// Bluetooth open their CyberDeck panels (SoundPanel, NetworkPanel, BluetoothPanel).
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Networking
import Quickshell.Bluetooth

Row {
    id: status
    spacing: 12
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined

    PwObjectTracker { objects: [ Pipewire.defaultAudioSink ] }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

    readonly property var net: {
        let wired = null, wifi = null;
        for (const d of Networking.devices.values) {
            if (!d.connected) continue;
            if (d.type === DeviceType.Wired) wired = d;
            else if (d.type === DeviceType.Wifi) wifi = d;
        }
        if (wired) return { icon: "󰈀", tip: "Ethernet" };
        if (wifi) {
            let s = 0.7, name = "";
            for (const n of wifi.networks.values) if (n.connected) { s = n.signalStrength; name = n.name; }
            if (s > 1) s = s / 100;
            const icons = ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"];
            return { icon: icons[Math.min(4, Math.floor(s * 5))], tip: "Wi-Fi " + name };
        }
        return { icon: "󰈁", tip: "Not connected" };
    }

    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery && battery.isLaptopBattery
    readonly property real batteryLevel: hasBattery ? (battery.percentage > 1 ? battery.percentage / 100 : battery.percentage) : 0

    BarText {
        visible: Config.item("volume")
        icon: true
        text: (status.muted ? "󰝟" : status.volume > 0.6 ? "󰕾" : status.volume > 0.25 ? "󰖀" : "󰕿")
              + " " + Math.round(status.volume * 100) + "%"
        font.pixelSize: Theme.fontSize
        onClicked: mouse => mouse.button === Qt.RightButton
            ? (status.sink.audio.muted = !status.sink.audio.muted)
            : (Popups.soundOpen = !Popups.soundOpen)
        onScrolled: delta => {
            if (status.sink && status.sink.audio)
                status.sink.audio.volume = Math.max(0, Math.min(1, status.volume + (delta > 0 ? 0.05 : -0.05)));
        }
    }
    BarText {
        visible: Config.item("network")
        icon: true
        text: status.net.icon
        onClicked: Popups.networkOpen = !Popups.networkOpen
    }
    BarText {
        readonly property var adapter: Bluetooth.defaultAdapter
        visible: Config.item("bluetooth") && adapter !== null
        icon: true
        text: String.fromCodePoint(0xF294)
        color: adapter && adapter.enabled && adapter.devices.values.some(d => d.connected) ? Theme.accent
             : adapter && adapter.enabled ? Theme.fg : Theme.fgDim
        onClicked: Popups.bluetoothOpen = !Popups.bluetoothOpen
    }
    BarText {
        visible: Config.item("battery") && status.hasBattery
        icon: true
        font.pixelSize: Theme.fontSize
        color: status.batteryLevel < 0.15 ? Theme.urgent : Theme.fg
        text: ["󰁺", "󰁼", "󰁾", "󰂀", "󰁹"][Math.min(4, Math.floor(status.batteryLevel * 5))]
              + " " + Math.round(status.batteryLevel * 100) + "%"
    }
    BarText {
        visible: Config.item("notifications")
        icon: true
        text: Notifs.dnd ? "󰂛" : Notifs.count > 0 ? "󱅫" : "󰂚"
        color: Notifs.count > 0 && !Notifs.dnd ? Theme.accent : Theme.fg
        onClicked: mouse => mouse.button === Qt.RightButton ? Notifs.setDnd(!Notifs.dnd)
                                                            : (Popups.notifOpen = !Popups.notifOpen)
    }
    BarText {
        visible: Config.item("power")
        icon: true
        accent: true
        text: ""
        onClicked: Sys.run("cyberdeck-power-menu")
    }
}
