// The network panel (the bar's network icon, or `qs -c cyberdeck ipc call network toggle`):
// Wi-Fi on/off, airplane mode, Ethernet, the Wi-Fi networks around you, connect / disconnect /
// forget, and hidden networks. The state and the NetworkManager calls live in Net.qml.
// "Advanced…" opens nm-connection-editor for VPNs, enterprise Wi-Fi and other edge cases.
import QtQuick
import Quickshell
import Quickshell.Networking

SidePanel {
    id: panel
    open: Popups.networkOpen
    onCloseRequested: Popups.networkOpen = false
    onEscapePressed: Net.expanded !== "" ? Net.expanded = "" : Popups.networkOpen = false
    Connections {
        target: Net
        function onExpandedChanged() { if (Net.expanded === "") panel.focusCard(); }
    }

    PanelHeader {
        glyph: Net.wired && Net.wired.connected ? Net.gWired : Net.airplane ? Net.gPlane : Net.gWifi
        title: "Network"
        subtitle: Net.scanning ? "Looking for networks…"
                : Net.wired && Net.wired.connected ? "Ethernet" + (Net.current ? " and Wi-Fi" : "")
                : Net.current ? "Wi-Fi · " + Net.current.name
                : Net.airplane ? "Airplane mode" : "Not connected"
        busy: Net.scanning
        PanelIconButton {
            visible: Net.wifi !== null && Net.wifiOn
            glyph: Net.gRefresh; tip: "Scan again"
            spinning: Net.scanning
            onClicked: Net.rescan()
        }
        PanelIconButton { glyph: Net.gCog; tip: "Advanced…"; onClicked: Net.advanced() }
    }

    // ---- quick switches
    Row {
        width: parent.width
        spacing: 10
        visible: Net.wifi !== null || Net.hasRadios
        PanelTile {
            width: Net.hasRadios ? (parent.width - 10) / 2 : parent.width
            visible: Net.wifi !== null
            glyph: Net.gWifi
            label: "Wi-Fi"
            sub: !Networking.wifiHardwareEnabled ? "Off by a switch" : Net.wifiOn ? (Net.current ? Net.current.name : "On") : "Off"
            on: Net.wifiOn
            enabled: Networking.wifiHardwareEnabled
            onToggled: Net.setWifi(!Networking.wifiEnabled)
        }
        PanelTile {
            width: Net.wifi !== null ? (parent.width - 10) / 2 : parent.width
            visible: Net.hasRadios
            glyph: Net.gPlane
            label: "Airplane"
            sub: Net.airplane ? "Radios off" : "Off"
            on: Net.airplane
            onToggled: Net.setAirplane(!Net.airplane)
        }
    }

    // ---- Ethernet
    PanelSection { visible: Net.wired !== null; text: "Ethernet" }
    Rectangle {
        id: wiredCard
        visible: Net.wired !== null
        readonly property var w: Net.wired
        readonly property bool up: w !== null && w.connected
        readonly property bool busy: w !== null && (w.state === ConnectionState.Connecting || w.state === ConnectionState.Disconnecting)
        width: parent.width; height: 60; radius: Theme.r(16)
        color: up ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14) : Theme.hover
        border.color: up ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45) : "transparent"
        Behavior on color { ColorAnimation { duration: Motion.ms(160) } }
        Text {
            id: wiredIcon
            anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
            width: 22; horizontalAlignment: Text.AlignHCenter
            text: Net.gWired; color: wiredCard.up ? Theme.accent : Theme.fgDim
            font.family: Theme.iconFont; font.pixelSize: 18
        }
        Column {
            anchors { left: wiredIcon.right; leftMargin: 12; right: wiredBtn.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            Text { text: "Wired"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold }
            Text {
                width: parent.width; elide: Text.ElideRight
                readonly property int mbps: wiredCard.w ? wiredCard.w.linkSpeed : 0
                text: !wiredCard.w ? ""
                    : wiredCard.busy ? (wiredCard.w.state === ConnectionState.Connecting ? "Connecting…" : "Disconnecting…")
                    : wiredCard.up ? ["Connected", mbps >= 1000 ? (mbps / 1000) + " Gb/s" : mbps > 0 ? mbps + " Mb/s" : "",
                                      Net.ips[wiredCard.w.name] || ""].filter(x => x !== "").join("  ·  ")
                    : !wiredCard.w.hasLink ? "Cable unplugged" : "Not connected"
                color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 12
            }
        }
        PanelButton {
            id: wiredBtn
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            visible: wiredCard.w !== null && (wiredCard.up || wiredCard.w.hasLink)
            text: wiredCard.up ? "Disconnect" : "Connect"
            accent: !wiredCard.up
            busy: wiredCard.busy
            onClicked: wiredCard.up ? Net.wiredDisconnect() : Net.wiredConnect()
        }
    }

    // ---- Wi-Fi
    PanelSection { visible: Net.wifi !== null; text: "Wi-Fi networks"; busy: Net.scanning }
    Text {
        visible: Net.wifi !== null && !Net.wifiOn
        width: parent.width
        text: Net.airplane ? "Airplane mode is on." : "Wi-Fi is off."
        color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 13
    }

    // the network you are on
    NetRow {
        visible: Net.current !== null
        width: parent.width
        net: Net.current
        isCurrent: true
    }

    // the others
    ListView {
        id: list
        visible: Net.wifi !== null && Net.wifiOn
        width: parent.width
        height: Math.max(36, Math.min(contentHeight, panel.height - 40 - y - 110))
        spacing: 4
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Net.others }
        delegate: NetRow {
            required property var modelData
            required property int index
            width: list.width
            net: modelData
            order: index
        }
        displaced: Transition { Anim { properties: "y"; base: 280 } }
        Text {
            visible: list.count === 0
            anchors.centerIn: parent
            text: Net.scanning ? "" : Net.current ? "No other networks around" : "No networks found"
            color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 13
        }
    }

    // a hidden network
    Rectangle {
        id: hidden
        visible: Net.wifi !== null && Net.wifiOn
        readonly property bool open: Net.expanded === "#hidden"
        width: parent.width
        height: open ? 48 + hiddenForm.implicitHeight + 8 : 44
        Behavior on height { Anim { base: 240 } }
        radius: Theme.r(14)
        color: open || hm.containsMouse ? Theme.hover : "transparent"
        Behavior on color { ColorAnimation { duration: Motion.ms(140) } }
        clip: true
        MouseArea {
            id: hm
            width: parent.width; height: 44
            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: {
                Net.expanded = hidden.open ? "" : "#hidden";
                if (hidden.open) ssidField.input.forceActiveFocus();
            }
        }
        Text {
            id: hiddenIcon
            x: 14; y: 12; width: 22; horizontalAlignment: Text.AlignHCenter
            text: Net.gHidden; color: Theme.fgDim
            font.family: Theme.iconFont; font.pixelSize: 15
        }
        Text {
            anchors { left: hiddenIcon.right; leftMargin: 12 }
            y: 12
            text: "Hidden network…"; color: Theme.fg
            font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold
        }
        Column {
            id: hiddenForm
            x: 14; y: 46; width: parent.width - 28
            spacing: 8
            opacity: hidden.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Motion.ms(180) } }
            PanelField { id: ssidField; width: parent.width; placeholder: "Network name"
                         onAccepted: hidPw.input.forceActiveFocus(); onEscaped: Net.expanded = "" }
            PanelField { id: hidPw; width: parent.width; placeholder: "Password (blank for an open network)"; secret: true
                         onAccepted: hidGo.clicked(); onEscaped: Net.expanded = "" }
            Row {
                spacing: 10
                bottomPadding: 6
                PanelButton {
                    id: hidGo
                    text: "Connect"; accent: true
                    busy: Net.pending === "#hidden"
                    onClicked: {
                        if (ssidField.input.text.trim() === "") { ssidField.input.forceActiveFocus(); return; }
                        Net.connectHidden(ssidField.input.text.trim(), hidPw.input.text);
                        hidPw.input.text = "";
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: text !== ""
                    text: Net.hiddenError
                    color: Theme.urgent; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
                }
            }
        }
    }

    PanelLink { text: "Advanced…   VPN, proxy, static IP"; onClicked: Net.advanced() }

    // ================================================================ parts

    // signal strength as four rising bars
    component Bars: Row {
        id: bars
        property real level: 0
        property bool lit: false
        spacing: 2
        Repeater {
            model: 4
            Rectangle {
                required property int index
                anchors.bottom: parent.bottom
                width: 4; height: 5 + index * 3.5; radius: 1.5
                color: bars.level * 4 > index + 0.25 ? (bars.lit ? Theme.accent : Theme.fg)
                                                     : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.18)
                Behavior on color { ColorAnimation { duration: Motion.ms(200) } }
            }
        }
    }

    // one Wi-Fi network; click it to open its actions (and the password field)
    component NetRow: Rectangle {
        id: row
        property var net: null
        property bool isCurrent: false
        property int order: 0
        readonly property string name: net ? net.name : ""
        readonly property bool open: Net.expanded === name && name !== ""
        readonly property bool busy: net !== null && (Net.pending === name || Net.busy(net))
        readonly property bool ent: Net.enterprise(net)
        readonly property bool needsPassword: net !== null && Net.secured(net) && !ent
                                              && (!net.known || Net.askPassword[name] === true)
        readonly property string error: Net.errors[name] || ""

        height: 54 + (open ? actions.implicitHeight + 6 : 0)
        Behavior on height { Anim { base: 240 } }
        radius: Theme.r(16)
        clip: true
        color: isCurrent ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
             : open || rm.containsMouse ? Theme.hover : "transparent"
        border.color: isCurrent ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45) : "transparent"
        Behavior on color { ColorAnimation { duration: Motion.ms(140) } }

        PanelStagger { id: stagger; order: row.order }
        Connections { target: Net; function onOpened() { stagger.play(); } }
        Connections {
            target: row.net
            ignoreUnknownSignals: true
            function onConnectionFailed(reason) { Net.failed(row.net, reason); }
        }

        MouseArea {
            id: rm
            width: parent.width; height: 54
            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: {
                Net.expanded = row.open ? "" : row.name;
                if (row.open && row.needsPassword && !row.isCurrent) pw.input.forceActiveFocus();
            }
        }
        Bars {
            id: rowBars
            x: 16; y: 20
            height: 15
            level: Net.level(row.net)
            lit: row.isCurrent
        }
        Column {
            anchors { left: rowBars.right; leftMargin: 14; right: tags.left; rightMargin: 8 }
            readonly property bool two: row.isCurrent || row.error !== "" || row.busy
            y: two ? 9 : 17
            Behavior on y { Anim { base: 200 } }
            Text {
                width: parent.width; elide: Text.ElideRight
                text: row.name
                color: Theme.fg; font.family: Theme.font; font.pixelSize: 14
                font.weight: row.isCurrent ? Font.Bold : Font.DemiBold
            }
            Text {
                visible: parent.two
                width: parent.width; elide: Text.ElideRight
                text: row.busy ? (Net.disconnecting(row.net) ? "Disconnecting…" : "Connecting…")
                    : row.error !== "" ? row.error
                    : ["Connected", Math.round(Net.level(row.net) * 100) + "%",
                       Net.wifi ? (Net.ips[Net.wifi.name] || "") : ""].filter(x => x !== "").join("  ·  ")
                color: row.error !== "" && !row.busy ? Theme.urgent : row.isCurrent ? Theme.accent : Theme.fgDim
                font.family: Theme.font; font.pixelSize: 12; font.weight: row.error !== "" ? Font.DemiBold : Font.Normal
            }
        }
        Row {
            id: tags
            anchors.right: parent.right; anchors.rightMargin: 16
            y: 19
            spacing: 8
            Text {
                visible: row.net !== null && row.net.known && !row.isCurrent
                anchors.verticalCenter: parent.verticalCenter
                text: "Saved"; color: Theme.accent
                font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold
            }
            Text {
                visible: Net.secured(row.net)
                anchors.verticalCenter: parent.verticalCenter
                text: Net.gLock; color: Theme.fgDim
                font.family: Theme.iconFont; font.pixelSize: 12
            }
        }

        // what opens under the row
        Column {
            id: actions
            x: 16; y: 54; width: parent.width - 32
            spacing: 8
            opacity: row.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Motion.ms(180) } }
            Text {
                visible: row.ent && !row.isCurrent
                width: parent.width; wrapMode: Text.Wrap
                text: "This network signs in with a user name (WPA Enterprise): set it up in Advanced…"
                color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 12
            }
            PanelField {
                id: pw
                visible: row.needsPassword && !row.isCurrent
                width: parent.width
                placeholder: "Password for " + row.name
                secret: true
                onAccepted: go.clicked()
                onEscaped: Net.expanded = ""
            }
            Row {
                spacing: 8
                bottomPadding: 8
                PanelButton {
                    id: go
                    visible: !row.isCurrent && !row.ent
                    text: "Connect"; accent: true
                    busy: row.busy
                    onClicked: {
                        if (row.needsPassword && pw.input.text === "") { pw.input.forceActiveFocus(); return; }
                        Net.connectTo(row.net, row.needsPassword ? pw.input.text : undefined);
                        pw.input.text = "";                    // the panel keeps no copy
                    }
                }
                PanelButton {
                    visible: row.isCurrent
                    text: "Disconnect"
                    busy: row.busy
                    onClicked: { row.net.disconnect(); Net.expanded = ""; }
                }
                PanelButton {
                    visible: row.net !== null && row.net.known
                    text: "Forget"; danger: true
                    onClicked: Net.forget(row.net)
                }
                PanelButton {
                    visible: row.ent && !row.isCurrent
                    text: "Advanced…"
                    onClicked: Net.advanced()
                }
            }
        }
    }
}
