// The notification centre and quick settings: Super+N, or the bell in the bar.
// Top: screenshot, settings, lock and power; Wi-Fi, Bluetooth, Do not disturb and Night light
// (click to switch, the arrow opens its panel); volume and brightness; what's playing.
// Below: notifications grouped by app, newest first, with Clear all.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris

PanelWindow {
    id: center
    readonly property bool bottom: Config.barPosition === "bottom"
    visible: Popups.notifOpen || emerge.closing
    screen: {
        const m = Hyprland.focusedMonitor;
        for (const s of Quickshell.screens) if (m && s.name === m.name) return s;
        return Quickshell.screens[0];
    }
    WlrLayershell.namespace: "cyberdeck-shell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Normal          // the panel lines up under the bar
    exclusiveZone: 0
    color: "transparent"

    function close() { Popups.notifOpen = false; }
    function run(cmd) { close(); Quickshell.execDetached(["sh", "-c", cmd]); }

    // ---------------------------------------------------------------- state
    PwObjectTracker { objects: [ Pipewire.defaultAudioSink ] }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null

    readonly property var wifiDev: {
        for (const d of Networking.devices.values) if (d.type === DeviceType.Wifi) return d;
        return null;
    }
    readonly property var wired: {
        for (const d of Networking.devices.values) if (d.type === DeviceType.Wired && d.connected) return d;
        return null;
    }
    readonly property string wifiName: {
        if (!wifiDev) return "";
        for (const n of wifiDev.networks.values) if (n.connected) return n.name;
        return "";
    }
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property int btConnected: {
        if (!adapter) return 0;
        let c = 0;
        for (const d of adapter.devices.values) if (d.connected) c++;
        return c;
    }

    // brightness: only when there's a screen backlight (laptops)
    property real brightness: -1                 // 0..1, -1 = none
    Process {
        id: readLight
        command: ["brightnessctl", "-m", "-c", "backlight", "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(",");
                center.brightness = p.length >= 4 ? (parseInt(p[3]) || 0) / 100 : -1;
            }
        }
        onExited: code => { if (code !== 0) center.brightness = -1; }
    }
    function setBrightness(v) {
        brightness = Math.max(0.01, Math.min(1, v));
        lightTimer.restart();
    }
    Timer { id: lightTimer; interval: 60
            onTriggered: Quickshell.execDetached(["brightnessctl", "-q", "-c", "backlight", "set",
                                                  Math.round(center.brightness * 100) + "%"]) }

    Connections {
        target: Popups
        function onNotifOpenChanged() { if (Popups.notifOpen) { readLight.running = true; panel.forceActiveFocus(); } }
    }

    // ---------------------------------------------------------------- look
    MouseArea { anchors.fill: parent; onClicked: center.close() }

    Rectangle {
        id: panel
        anchors.right: parent.right
        anchors.top: center.bottom ? undefined : parent.top
        anchors.bottom: center.bottom ? parent.bottom : undefined
        anchors.margins: Theme.gap
        width: 400
        height: Math.min(parent.height - 2 * Theme.gap, inner.implicitHeight + 36)
        radius: Theme.r(26)
        color: Theme.panel
        border.color: Theme.edge
        GlassSheen { }
        focus: true
        Keys.onEscapePressed: center.close()
        MouseArea { anchors.fill: parent }           // clicks inside don't close it
        Emerge {                                     // grows out of the bell (Emerge.qml)
            id: emerge
            open: Popups.notifOpen
            readonly property real zone: Config.autoHide ? 0 : Theme.barHeight + Theme.gap
            screenX: (center.screen ? center.screen.width : 1920) - Theme.gap - panel.width
            screenY: center.bottom ? (center.screen ? center.screen.height : 1080) - zone - Theme.gap - panel.height
                                   : zone + Theme.gap
            fallbackX: panel.width - 60
            fallbackY: center.bottom ? panel.height + 24 : -24
        }

        Flickable {
            id: flick
            anchors.fill: parent
            anchors.margins: 18
            contentHeight: inner.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: inner
                width: flick.width
                spacing: 14

                // ---- time and the round buttons
                Item {
                    width: parent.width; height: 44
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text { text: Sys.time; color: Theme.fg; font.family: Theme.font; font.pixelSize: 20; font.weight: Font.Bold }
                        Text { text: Sys.date; color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 11 }
                    }
                    Row {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        MenuButton { width: 38; height: 38; glyph: "󰹑"; tip: "Screenshot"
                                     onClicked: center.run("sleep 0.4; hyprshot -m region --clipboard-only") }
                        MenuButton { width: 38; height: 38; glyph: "󰒓"; tip: "Settings"
                                     onClicked: center.run("cyberdeck-settings") }
                        MenuButton { width: 38; height: 38; glyph: "󰌾"; tip: "Lock"
                                     onClicked: center.run("loginctl lock-session") }
                        MenuButton { width: 38; height: 38; glyph: "󰐥"; tip: "Power"; danger: true
                                     onClicked: center.run("cyberdeck-power-menu") }
                    }
                }

                // ---- quick toggles
                Grid {
                    columns: 2; spacing: 8
                    width: parent.width
                    Toggle {
                        glyph: !center.wifiDev ? (center.wired ? "󰈀" : "󰤮") : on ? "󰤨" : "󰤭"
                        title: center.wifiDev ? "Wi-Fi" : "Network"
                        sub: !center.wifiDev ? (center.wired ? "Ethernet" : "Not connected")
                             : !Networking.wifiEnabled ? "Off" : center.wifiName || "Not connected"
                        on: center.wifiDev ? Networking.wifiEnabled : center.wired !== null
                        more: true
                        onToggled: { if (center.wifiDev) Networking.wifiEnabled = !Networking.wifiEnabled; else openMore(); }
                        onOpenMore: center.run("command -v cyberdeck-network >/dev/null && exec cyberdeck-network || exec nm-connection-editor")
                    }
                    Toggle {
                        glyph: !center.adapter ? "󰂲" : on ? (center.btConnected > 0 ? "󰂱" : "󰂯") : "󰂲"
                        title: "Bluetooth"
                        sub: !center.adapter ? "No adapter" : !center.adapter.enabled ? "Off"
                             : center.btConnected > 0 ? center.btConnected + " connected" : "On"
                        on: center.adapter ? center.adapter.enabled : false
                        enabled: center.adapter !== null
                        more: true
                        onToggled: if (center.adapter) center.adapter.enabled = !center.adapter.enabled
                        onOpenMore: center.run("command -v cyberdeck-bluetooth >/dev/null && exec cyberdeck-bluetooth || exec blueman-manager")
                    }
                    Toggle {
                        glyph: on ? "󰂛" : "󰂚"
                        title: "Do not disturb"
                        sub: on ? "Popups paused" : "Off"
                        on: Notifs.dnd
                        onToggled: Notifs.setDnd(!Notifs.dnd)
                    }
                    Toggle {
                        glyph: on ? "󰖔" : "󰖙"
                        title: "Night light"
                        sub: on ? "Warmer screen" : "Off"
                        on: Notifs.nightLight
                        onToggled: Notifs.setNightLight(!Notifs.nightLight)
                    }
                }

                // ---- sliders
                Slide {
                    visible: center.sink !== null
                    glyph: center.muted ? "󰝟" : center.volume > 0.6 ? "󰕾" : center.volume > 0.25 ? "󰖀" : "󰕿"
                    value: center.muted ? 0 : center.volume
                    label: center.muted ? "Off" : Math.round(center.volume * 100) + "%"
                    onGlyphClicked: if (center.sink && center.sink.audio) center.sink.audio.muted = !center.muted
                    onMoved: v => { if (center.sink && center.sink.audio) {
                        center.sink.audio.muted = false; center.sink.audio.volume = v; } }
                }
                Slide {
                    visible: center.brightness >= 0
                    glyph: "󰃟"
                    value: Math.max(0, center.brightness)
                    label: Math.round(Math.max(0, center.brightness) * 100) + "%"
                    onMoved: v => center.setBrightness(v)
                }

                // ---- now playing
                Rectangle {
                    visible: center.player !== null && center.player.trackTitle !== ""
                    width: parent.width; height: 72
                    radius: Theme.r(18)
                    color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.05)
                    Rectangle {
                        id: art
                        x: 10; anchors.verticalCenter: parent.verticalCenter
                        width: 52; height: 52; radius: Theme.r(14); clip: true
                        color: Theme.hover
                        Image { id: cover; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true
                                source: center.player && center.player.trackArtUrl ? center.player.trackArtUrl : ""
                                visible: status === Image.Ready }
                        Glyph { anchors.fill: parent; visible: cover.status !== Image.Ready; text: "󰎆"
                                color: Theme.accent; size: 22 }
                    }
                    Column {
                        anchors { left: art.right; leftMargin: 12; right: ctl.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        spacing: 2
                        Text { width: parent.width; elide: Text.ElideRight; text: center.player ? center.player.trackTitle : ""
                               color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold }
                        Text { width: parent.width; elide: Text.ElideRight; text: center.player ? center.player.trackArtist : ""
                               color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 11 }
                    }
                    Row {
                        id: ctl
                        anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Repeater {
                            model: [
                                { glyph: "󰒮", act: "previous" },
                                { glyph: center.player && center.player.isPlaying ? "󰏤" : "󰐊", act: "toggle" },
                                { glyph: "󰒭", act: "next" }
                            ]
                            Rectangle {
                                required property var modelData
                                width: 32; height: 32; radius: 16
                                color: modelData.act === "toggle" ? Theme.accent : pm.containsMouse ? Theme.hover : "transparent"
                                Glyph { anchors.fill: parent; text: parent.modelData.glyph
                                        color: parent.modelData.act === "toggle" ? Theme.accentFg : Theme.fg
                                        size: 15; nudgeX: parent.modelData.act === "toggle" && text === "󰐊" ? 1 : 0 }
                                MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { const p = center.player; if (!p) return;
                                                 if (parent.modelData.act === "toggle") p.togglePlaying();
                                                 else if (parent.modelData.act === "next") p.next(); else p.previous(); } }
                            }
                        }
                    }
                }

                // ---- notifications
                Item {
                    width: parent.width; height: 26
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Notifications" + (Notifs.count > 0 ? "  ·  " + Notifs.count : "")
                        color: Theme.fgDim
                        font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold; font.capitalization: Font.AllUppercase
                    }
                    Rectangle {
                        visible: Notifs.count > 0
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        width: clearText.implicitWidth + 20; height: 26; radius: 13
                        color: cl.containsMouse ? Theme.accent : Theme.hover
                        Behavior on color { ColorAnimation { duration: Motion.ms(120) } }
                        Text { id: clearText; anchors.centerIn: parent; text: "Clear all"
                               color: cl.containsMouse ? Theme.accentFg : Theme.fg
                               font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold }
                        MouseArea { id: cl; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Notifs.clearAll() }
                    }
                }
                Column {                                         // nothing here
                    visible: Notifs.count === 0
                    width: parent.width
                    topPadding: 18; bottomPadding: 18
                    spacing: 6
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Notifs.dnd ? "󰂛" : "󰂚"
                           color: Theme.fgDim; font.family: Theme.iconFont; font.pixelSize: 28 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "You're all caught up"
                           color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 13 }
                }
                Repeater {
                    model: Notifs.groups
                    Column {
                        id: group
                        required property var modelData
                        width: inner.width
                        spacing: 6
                        Item {
                            width: parent.width; height: 24
                            IconImage { id: gi; width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter
                                        source: group.modelData.icon; visible: group.modelData.icon !== "" }
                            Text {
                                anchors.left: gi.visible ? gi.right : parent.left; anchors.leftMargin: gi.visible ? 8 : 0
                                anchors.verticalCenter: parent.verticalCenter
                                text: group.modelData.app + (group.modelData.items.length > 1 ? "  " + group.modelData.items.length : "")
                                color: Theme.fg; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
                            }
                            Text {
                                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                text: "Clear"; color: grpClear.containsMouse ? Theme.accent : Theme.fgDim
                                font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold
                                MouseArea { id: grpClear; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor; onClicked: Notifs.clearApp(group.modelData.app) }
                            }
                        }
                        Repeater {
                            model: group.modelData.items
                            NotifCard {
                                required property var modelData
                                width: group.width
                                notif: modelData
                                compact: true
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- pieces
    // a quick toggle: click switches it, the arrow (more) opens its panel
    component Toggle: Rectangle {
        id: tg
        property string glyph: ""
        property string title: ""
        property string sub: ""
        property bool on: false
        property bool more: false
        signal toggled()
        signal openMore()
        width: parent ? (parent.width - 8) / 2 : 180; height: 58
        radius: Theme.r(18)
        opacity: enabled ? 1 : 0.5
        color: on ? Theme.accent : tm.containsMouse ? Theme.hover : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.06)
        Behavior on color { ColorAnimation { duration: Motion.ms(180) } }
        MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: tg.toggled() }
        Glyph {
            id: tgGlyph
            x: 12; anchors.verticalCenter: parent.verticalCenter
            width: 24; height: 24
            text: tg.glyph; color: tg.on ? Theme.accentFg : Theme.fg
            size: 18
        }
        Column {
            anchors { left: tgGlyph.right; leftMargin: 12; right: moreBtn.visible ? moreBtn.left : parent.right
                      rightMargin: 6; verticalCenter: parent.verticalCenter }
            Text { width: parent.width; elide: Text.ElideRight; text: tg.title
                   color: tg.on ? Theme.accentFg : Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold }
            Text { width: parent.width; elide: Text.ElideRight; text: tg.sub
                   color: tg.on ? Qt.rgba(Theme.accentFg.r, Theme.accentFg.g, Theme.accentFg.b, 0.75) : Theme.fgDim
                   font.family: Theme.font; font.pixelSize: 11 }
        }
        Rectangle {
            id: moreBtn
            visible: tg.more
            anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
            width: 28; height: 28; radius: 14
            color: mm.containsMouse ? (tg.on ? Qt.rgba(0, 0, 0, 0.18) : Theme.hover) : "transparent"
            Glyph { anchors.fill: parent; text: "󰅂"; color: tg.on ? Theme.accentFg : Theme.fgDim; size: 13 }
            MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: tg.openMore() }
        }
    }

    // a level slider: drag or click the track; the glyph can be clicked (mute)
    component Slide: Item {
        id: sl
        property string glyph: ""
        property string label: ""
        property real value: 0
        signal moved(real v)
        signal glyphClicked()
        width: parent ? parent.width : 360; height: 36
        Rectangle {
            id: slGlyph
            width: 36; height: 36; radius: 18
            color: gm.containsMouse ? Theme.hover : "transparent"
            Glyph { anchors.fill: parent; text: sl.glyph; color: Theme.accent; size: 17 }
            MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: sl.glyphClicked() }
        }
        Item {
            id: track
            anchors { left: slGlyph.right; leftMargin: 8; right: slLabel.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            height: 24
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 8; radius: 4
                color: Theme.hover
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, sl.value)); height: parent.height; radius: 4
                    color: Theme.accent
                    Behavior on width { enabled: !drag.pressed; Anim { base: 140 } }
                }
            }
            Rectangle {                                  // the knob
                x: (parent.width - width) * Math.max(0, Math.min(1, sl.value))
                anchors.verticalCenter: parent.verticalCenter
                width: drag.pressed ? 18 : 14; height: width; radius: width / 2
                color: Theme.fg
                Behavior on width { Anim { base: 120 } }
            }
            MouseArea {
                id: drag
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                function set(x) { sl.moved(Math.max(0, Math.min(1, x / width))); }
                onPressed: mouse => set(mouse.x)
                onPositionChanged: mouse => { if (pressed) set(mouse.x); }
                onWheel: wheel => sl.moved(Math.max(0, Math.min(1, sl.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
            }
        }
        Text {
            id: slLabel
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            width: 40; horizontalAlignment: Text.AlignRight
            text: sl.label; color: Theme.fg
            font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
        }
    }
}
