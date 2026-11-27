// The Bluetooth panel (the bar's Bluetooth icon, or `qs -c cyberdeck ipc call bluetooth toggle`):
// on/off, visible to other devices, your devices (battery where they report it) and devices
// nearby; pair (with the pairing code), connect, disconnect, forget. The state lives in Bt.qml.
// "Advanced…" opens blueman-manager (sending files, device details).
import QtQuick
import Quickshell
import Quickshell.Bluetooth

SidePanel {
    id: panel
    open: Popups.bluetoothOpen
    onCloseRequested: { if (Bt.prompt) Bt.answer(false, ""); Popups.bluetoothOpen = false; }
    onEscapePressed: Bt.prompt ? Bt.answer(false, "") : Bt.expanded !== "" ? Bt.expanded = "" : Popups.bluetoothOpen = false
    // Enter accepts a code to confirm or a device to allow
    onReturnPressed: if (Bt.prompt && (Bt.prompt.kind === "confirm" || Bt.prompt.kind === "authorize")) Bt.answer(true, "")
    Connections {
        target: Bt
        function onExpandedChanged() { if (Bt.expanded === "") panel.focusCard(); }
        function onPromptChanged() { if (Bt.prompt && (Bt.prompt.kind === "pin" || Bt.prompt.kind === "passkey")) codeField.input.forceActiveFocus(); }
    }

    PanelHeader {
        glyph: Bt.gBt
        title: "Bluetooth"
        subtitle: !Bt.present ? "No Bluetooth adapter"
                : Bt.blocked ? "Off (airplane mode)"
                : !Bt.on ? "Off"
                : Bt.scanning ? "Looking for devices…"
                : Bt.connectedCount > 0 ? Bt.connectedCount + " connected"
                : "On"
        busy: Bt.scanning
        PanelIconButton {
            visible: Bt.on
            glyph: Bt.gRefresh; tip: "Search again"
            spinning: Bt.scanning
            onClicked: Bt.rescan()
        }
        PanelIconButton { glyph: Bt.gCog; tip: "Advanced…"; onClicked: Bt.advanced() }
    }

    // ---- a pairing code to confirm or type (from cyberdeck-bluetooth-agent)
    Rectangle {
        id: promptCard
        visible: Bt.prompt !== null
        readonly property var p: Bt.prompt
        readonly property bool typing: p !== null && (p.kind === "pin" || p.kind === "passkey")
        width: parent.width
        height: promptCol.implicitHeight + 28
        radius: Theme.r(16)
        color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
        border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55)
        onVisibleChanged: if (visible) promptIn.play()
        PanelStagger { id: promptIn }
        Column {
            id: promptCol
            x: 16; y: 14; width: parent.width - 32
            spacing: 10
            Row {
                spacing: 10
                Glyph { anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22
                        text: Bt.gKey; size: 15; color: Theme.accent }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: promptCard.p ? "Pairing with " + promptCard.p.name : ""
                    color: Theme.fg; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Bold
                }
            }
            Text {
                width: parent.width; wrapMode: Text.Wrap
                readonly property string k: promptCard.p ? promptCard.p.kind : ""
                text: k === "confirm" ? "Check that the device shows the same code:"
                    : k === "display" ? "Type this code on the device, then press Enter there:"
                    : k === "authorize" ? "Allow this device to connect?"
                    : "Type the code shown on the device (often 0000 or 1234 for older ones):"
                color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 12
            }
            Text {                                          // the code, big and spaced out
                visible: promptCard.p !== null && (promptCard.p.kind === "confirm" || promptCard.p.kind === "display")
                text: promptCard.p ? String(promptCard.p.value).split("").join(" ") : ""
                color: Theme.accent; font.family: Theme.font; font.pixelSize: 26; font.weight: Font.Bold
                font.letterSpacing: 2
            }
            PanelField {
                id: codeField
                visible: promptCard.typing
                width: parent.width
                placeholder: "Code"
                onAccepted: okBtn.clicked()
                onEscaped: Bt.answer(false, "")
            }
            Row {
                spacing: 8
                PanelButton {
                    id: okBtn
                    visible: promptCard.p !== null && promptCard.p.kind !== "display"
                    text: promptCard.p && promptCard.p.kind === "authorize" ? "Allow" : "Pair"
                    accent: true
                    onClicked: {
                        if (promptCard.typing && codeField.input.text.trim() === "") { codeField.input.forceActiveFocus(); return; }
                        Bt.answer(true, promptCard.typing ? codeField.input.text.trim() : "");
                        codeField.input.text = "";
                    }
                }
                PanelButton {
                    text: promptCard.p && promptCard.p.kind === "display" ? "Hide" : "Cancel"
                    onClicked: { Bt.answer(false, ""); codeField.input.text = ""; }
                }
            }
        }
    }

    // ---- quick switches
    Row {
        width: parent.width
        spacing: 10
        visible: Bt.present
        PanelTile {
            width: (parent.width - 10) / 2
            glyph: Bt.gBt
            label: "Bluetooth"
            sub: Bt.switching ? "…" : Bt.blocked ? "Blocked" : Bt.on ? "On" : "Off"
            on: Bt.on
            onToggled: Bt.setPower(!Bt.on)
        }
        PanelTile {
            width: (parent.width - 10) / 2
            glyph: Bt.gEye
            label: "Visible"
            sub: Bt.on && Bt.adapter.discoverable ? "As " + Bt.adapter.name : "Hidden"
            on: Bt.on && Bt.adapter.discoverable
            enabled: Bt.on
            onToggled: Bt.setVisible(!Bt.adapter.discoverable)
        }
    }

    Text {
        visible: !Bt.present || !Bt.on
        width: parent.width
        wrapMode: Text.Wrap
        text: !Bt.present ? "This computer has no Bluetooth adapter, or it is switched off in the firmware."
            : Bt.blocked ? "Airplane mode has Bluetooth off. Switching Bluetooth on turns it back on."
            : "Bluetooth is off."
        color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 13
    }

    // ---- your devices
    PanelSection { visible: Bt.on && Bt.mine.length > 0; text: "My devices" }
    ListView {
        id: mineList
        visible: Bt.on && Bt.mine.length > 0
        width: parent.width
        height: Math.min(contentHeight, 260)
        spacing: 4
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Bt.mine }
        delegate: DevRow { required property var modelData; required property int index
                           width: mineList.width; dev: modelData; order: index }
        displaced: Transition { Anim { properties: "y"; base: 260 } }
    }

    // ---- nearby
    PanelSection { visible: Bt.on; text: "Nearby"; busy: Bt.scanning }
    ListView {
        id: nearList
        visible: Bt.on
        width: parent.width
        height: Math.max(36, Math.min(contentHeight, panel.height - 40 - y - 110))
        spacing: 4
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Bt.nearby }
        delegate: DevRow { required property var modelData; required property int index
                           width: nearList.width; dev: modelData; order: index + Bt.mine.length }
        displaced: Transition { Anim { properties: "y"; base: 260 } }
        Text {
            visible: nearList.count === 0
            anchors.centerIn: parent
            text: Bt.scanning ? "Put your device in pairing mode" : "Nothing found nearby"
            color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 13
        }
    }
    Text {
        visible: Bt.on && Bt.unnamed > 0
        width: parent.width
        text: "and " + Bt.unnamed + " device" + (Bt.unnamed === 1 ? "" : "s") + " without a name"
        color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 11
    }

    PanelLink { text: "Advanced…   send files, device details"; onClicked: Bt.advanced() }

    // ================================================================ parts

    // one device; click it for its actions
    component DevRow: Rectangle {
        id: row
        property var dev: null
        property int order: 0
        readonly property string addr: dev ? dev.address : ""
        readonly property bool open: Bt.expanded === addr && addr !== ""
        readonly property bool mine: dev !== null && (dev.paired || dev.bonded)
        readonly property bool busy: dev !== null && (dev.pairing || dev.state === BluetoothDeviceState.Connecting
                                                      || dev.state === BluetoothDeviceState.Disconnecting
                                                      || (Bt.pending === addr && !dev.connected))
        readonly property string error: Bt.errors[addr] || ""

        height: 54 + (open ? actions.implicitHeight + 6 : 0)
        Behavior on height { Anim { base: 240 } }
        radius: Theme.r(16)
        clip: true
        color: dev && dev.connected ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
             : open || rm.containsMouse ? Theme.hover : "transparent"
        border.color: dev && dev.connected ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45) : "transparent"
        Behavior on color { ColorAnimation { duration: Motion.ms(160) } }

        PanelStagger { id: st; order: row.order }
        Connections { target: Bt; function onOpened() { st.play(); } }

        // how a pair / connect ends (the module reports states, not errors)
        property bool wasTrying: false
        Connections {
            target: row.dev
            ignoreUnknownSignals: true
            function onPairingChanged() {
                if (row.dev.pairing) { row.wasTrying = true; return; }
                if (row.dev.paired || row.dev.bonded) Bt.paired(row.dev);
                else Bt.finished(row.dev, false, "Couldn't pair");
            }
            function onStateChanged() {
                const s = row.dev.state;
                if (s === BluetoothDeviceState.Connecting) row.wasTrying = true;
                else if (s === BluetoothDeviceState.Connected) { row.wasTrying = false; Bt.finished(row.dev, true, ""); }
                else if (s === BluetoothDeviceState.Disconnected && row.wasTrying && !row.dev.pairing) {
                    row.wasTrying = false;
                    Bt.finished(row.dev, false, "Couldn't connect: is it on and in range?");
                }
            }
        }

        MouseArea {
            id: rm
            width: parent.width; height: 54
            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: Bt.expanded = row.open ? "" : row.addr
        }
        Glyph {
            id: icon
            x: 14; y: 14; width: 26; height: 26
            text: Bt.glyph(row.dev); size: 16
            color: row.dev && row.dev.connected ? Theme.accent : Theme.fgDim
        }
        Column {
            anchors { left: icon.right; leftMargin: 14; right: battery.left; rightMargin: 8 }
            readonly property bool two: row.busy || row.error !== "" || (row.dev !== null && row.dev.connected) || !row.mine
            y: two ? 9 : 17
            Behavior on y { Anim { base: 200 } }
            Text {
                width: parent.width; elide: Text.ElideRight
                text: Bt.name(row.dev)
                color: Theme.fg; font.family: Theme.font; font.pixelSize: 14
                font.weight: row.dev && row.dev.connected ? Font.Bold : Font.DemiBold
            }
            Text {
                visible: parent.two
                width: parent.width; elide: Text.ElideRight
                text: !row.dev ? ""
                    : row.dev.pairing ? "Pairing…"
                    : row.dev.state === BluetoothDeviceState.Disconnecting ? "Disconnecting…"
                    : row.busy ? "Connecting…"
                    : row.error !== "" ? row.error
                    : row.dev.connected ? "Connected"
                    : "Not paired"
                color: row.error !== "" && !row.busy ? Theme.urgent : row.dev && row.dev.connected ? Theme.accent : Theme.fgDim
                font.family: Theme.font; font.pixelSize: 12; font.weight: row.error !== "" ? Font.DemiBold : Font.Normal
            }
        }
        Row {
            id: battery
            visible: row.dev !== null && row.dev.batteryAvailable
            anchors.right: parent.right; anchors.rightMargin: 16
            y: 19
            spacing: 5
            readonly property real b: row.dev ? (row.dev.battery > 1 ? row.dev.battery / 100 : row.dev.battery) : 0
            Text { anchors.verticalCenter: parent.verticalCenter
                   text: String.fromCodePoint([0xF244, 0xF243, 0xF242, 0xF241, 0xF240][Math.min(4, Math.floor(battery.b * 5))])
                   color: battery.b < 0.2 ? Theme.urgent : Theme.fgDim; font.family: Theme.iconFont; font.pixelSize: 12 }
            Text { anchors.verticalCenter: parent.verticalCenter
                   text: Math.round(battery.b * 100) + "%"
                   color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold }
        }

        Row {
            id: actions
            x: 16; y: 54
            spacing: 8
            bottomPadding: 10
            opacity: row.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Motion.ms(180) } }
            PanelButton {
                visible: !row.mine
                text: "Pair"; accent: true
                busy: row.busy
                onClicked: Bt.pair(row.dev)
            }
            PanelButton {
                visible: row.mine && row.dev !== null && !row.dev.connected
                text: "Connect"; accent: true
                busy: row.busy
                onClicked: Bt.connectTo(row.dev)
            }
            PanelButton {
                visible: row.dev !== null && row.dev.connected
                text: "Disconnect"
                busy: row.busy
                onClicked: Bt.disconnectFrom(row.dev)
            }
            PanelButton {
                visible: row.mine
                text: "Forget"; danger: true
                onClicked: Bt.forget(row.dev)
            }
        }
    }
}
