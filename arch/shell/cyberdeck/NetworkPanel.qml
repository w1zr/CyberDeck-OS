// The network panel (the bar's network icon, or `qs -c cyberdeck ipc call network toggle`):
// Wi-Fi on/off, airplane mode, Ethernet, the Wi-Fi networks around you, connect / disconnect /
// forget, and hidden networks. The state and the NetworkManager calls live in Net.qml.
// "Advanced…" opens nm-connection-editor for VPNs, enterprise Wi-Fi and other edge cases.
// Esc or a click outside closes it.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Networking

PanelWindow {
    id: panel

    readonly property bool bottom: Config.barPosition === "bottom"
    readonly property bool want: Popups.networkOpen
    visible: want || closing.running
    WlrLayershell.namespace: "cyberdeck-shell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: want ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    anchors { top: !bottom; bottom: bottom; right: true }
    margins { top: Theme.barHeight + Theme.gap * 2; bottom: Theme.barHeight + Theme.gap * 2; right: Theme.gap * 2 }
    exclusiveZone: 0
    implicitWidth: 420
    implicitHeight: Math.min(680, (screen ? screen.height : 900) - Theme.barHeight - Theme.gap * 6)
    color: "transparent"
    // only the card takes the pointer; the rest of this window lets clicks through
    mask: Region { item: card }

    HyprlandFocusGrab {
        windows: [ panel ]
        active: panel.want
        onCleared: Popups.networkOpen = false
    }

    onWantChanged: {
        if (want) { closing.stop(); opening.restart(); card.forceActiveFocus(); }
        else if (Motion.ms(220) > 0) closing.restart();
    }
    Connections {
        target: Net
        function onExpandedChanged() { if (Net.expanded === "") card.forceActiveFocus(); }
    }

    Rectangle {
        id: card
        anchors { right: parent.right; top: panel.bottom ? undefined : parent.top; bottom: panel.bottom ? parent.bottom : undefined }
        width: 400
        height: Math.min(panel.height, body.implicitHeight + 40)
        Behavior on height { Anim { base: 260 } }
        radius: Theme.r(26)
        color: Theme.panel
        border.color: Theme.edge
        clip: true
        focus: true
        Keys.onEscapePressed: Net.expanded !== "" ? Net.expanded = "" : Popups.networkOpen = false
        MouseArea { anchors.fill: parent; onClicked: card.forceActiveFocus() }   // clicks inside don't close it

        // opens from the bar: fades in, grows and drops into place; closes the other way
        transformOrigin: panel.bottom ? Item.BottomRight : Item.TopRight
        transform: Translate { id: shift; y: 0 }
        ParallelAnimation {
            id: opening
            NumberAnimation { target: card; property: "opacity"; from: 0; to: 1
                              duration: Motion.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard }
            NumberAnimation { target: card; property: "scale"; from: 0.94; to: 1
                              duration: Motion.ms(400); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.enter }
            NumberAnimation { target: shift; property: "y"; from: panel.bottom ? 18 : -18; to: 0
                              duration: Motion.ms(400); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.enter }
        }
        ParallelAnimation {
            id: closing
            NumberAnimation { target: card; property: "opacity"; to: 0
                              duration: Motion.ms(200); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.exit }
            NumberAnimation { target: card; property: "scale"; to: 0.96
                              duration: Motion.ms(220); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.exit }
            NumberAnimation { target: shift; property: "y"; to: panel.bottom ? 10 : -10
                              duration: Motion.ms(220); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.exit }
        }

        Column {
            id: body
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
            spacing: 14

            // ---- header: a glyph that sends out rings while it scans, the title, rescan and Advanced
            Item {
                width: parent.width; height: 48
                z: 2                                            // button labels over the tiles below
                Item {
                    id: badge
                    width: 44; height: 44
                    anchors.verticalCenter: parent.verticalCenter
                    Repeater {                                  // scan rings
                        model: 2
                        Rectangle {
                            id: ring
                            required property int index
                            anchors.centerIn: parent
                            width: 44; height: 44; radius: Theme.r(22)
                            color: "transparent"
                            border.color: Theme.accent; border.width: 2
                            opacity: 0
                            readonly property bool go: Net.scanning && panel.visible && Motion.on
                            onGoChanged: if (go) pulse.restart(); else { pulse.stop(); opacity = 0; scale = 1; }
                            SequentialAnimation {
                                id: pulse
                                loops: Animation.Infinite
                                PauseAnimation { duration: ring.index * 700 }
                                ParallelAnimation {
                                    NumberAnimation { target: ring; property: "scale"; from: 1; to: 1.9; duration: 1400; easing.type: Easing.OutCubic }
                                    NumberAnimation { target: ring; property: "opacity"; from: 0.75; to: 0; duration: 1400; easing.type: Easing.OutCubic }
                                }
                                PauseAnimation { duration: (1 - ring.index) * 700 }
                            }
                        }
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.r(22)
                        color: Theme.accent
                        Text {
                            anchors.centerIn: parent
                            text: Net.wired && Net.wired.connected ? Net.gWired : Net.airplane ? Net.gPlane : Net.gWifi
                            color: Theme.accentFg
                            font.family: Theme.iconFont; font.pixelSize: 19
                        }
                    }
                }
                Column {
                    anchors { left: badge.right; leftMargin: 12; right: tools.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    Text { text: "Network"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 17; font.weight: Font.Bold }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: Net.scanning ? "Looking for networks…"
                            : Net.wired && Net.wired.connected ? "Ethernet" + (Net.current ? " and Wi-Fi" : "")
                            : Net.current ? "Wi-Fi · " + Net.current.name
                            : Net.airplane ? "Airplane mode" : "Not connected"
                        color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 12
                    }
                }
                Row {
                    id: tools
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 8
                    IconBtn {
                        visible: Net.wifi !== null && Net.wifiOn
                        glyph: Net.gRefresh; tip: "Scan again"
                        spinning: Net.scanning
                        onClicked: Net.rescan()
                    }
                    IconBtn { glyph: Net.gCog; tip: "Advanced…"; onClicked: Net.advanced() }
                }
            }

            // ---- quick switches
            Row {
                width: parent.width
                spacing: 10
                visible: Net.wifi !== null || Net.hasRadios
                Tile {
                    width: Net.hasRadios ? (parent.width - 10) / 2 : parent.width
                    visible: Net.wifi !== null
                    glyph: Net.gWifi
                    label: "Wi-Fi"
                    sub: !Networking.wifiHardwareEnabled ? "Off by a switch" : Net.wifiOn ? (Net.current ? Net.current.name : "On") : "Off"
                    on: Net.wifiOn
                    enabled: Networking.wifiHardwareEnabled
                    onToggled: Net.setWifi(!Networking.wifiEnabled)
                }
                Tile {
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
            Section { visible: Net.wired !== null; text: "Ethernet" }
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
                Btn {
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
            Item {
                visible: Net.wifi !== null
                width: parent.width; height: 16
                Section { id: wifiTitle; text: "Wi-Fi networks"; anchors.verticalCenter: parent.verticalCenter }
                Rectangle {                                  // a light that sweeps along while it scans
                    anchors { left: wifiTitle.right; leftMargin: 12; right: parent.right; verticalCenter: parent.verticalCenter }
                    height: 2; radius: 1
                    color: Theme.line
                    clip: true
                    opacity: Net.scanning ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Motion.ms(240) } }
                    Rectangle {
                        id: sweep
                        width: parent.width * 0.35; height: parent.height; radius: 1
                        color: Theme.accent
                        x: -width
                        NumberAnimation {
                            id: sweepAnim
                            target: sweep; property: "x"
                            from: -sweep.width; to: sweep.parent.width
                            duration: 1200; easing.type: Easing.InOutQuad; loops: Animation.Infinite
                        }
                        readonly property bool go: Net.scanning && panel.visible && Motion.on
                        onGoChanged: if (go) sweepAnim.restart(); else sweepAnim.stop()
                    }
                }
            }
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
                    Field { id: ssidField; width: parent.width; placeholder: "Network name"
                            onAccepted: hidPw.input.forceActiveFocus() }
                    Field { id: hidPw; width: parent.width; placeholder: "Password (blank for an open network)"; secret: true
                            onAccepted: hidGo.clicked() }
                    Row {
                        spacing: 10
                        bottomPadding: 6
                        Btn {
                            id: hidGo
                            text: "Connect"; accent: true
                            busy: Net.pending === "#hidden"
                            onClicked: {
                                if (ssidField.input.text.trim() === "") { ssidField.input.forceActiveFocus(); return; }
                                Net.connectHidden(ssidField.input.text.trim(), hidPw.input.text);
                                hidPw.input.text = "";
                            }
                        }
                        ErrorText { anchors.verticalCenter: parent.verticalCenter; text: Net.hiddenError }
                    }
                }
            }

            // Advanced: nm-connection-editor for VPNs and everything else
            Rectangle {
                width: parent.width; height: 40; radius: Theme.r(12)
                color: am.containsMouse ? Theme.hover : "transparent"
                Behavior on color { ColorAnimation { duration: Motion.ms(140) } }
                Text {
                    anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                    text: "Advanced…   VPN, proxy, static IP"
                    color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 12
                }
                Text {
                    anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    text: Net.gChevron; color: Theme.fgDim
                    font.family: Theme.iconFont; font.pixelSize: 11
                }
                MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: Net.advanced() }
            }
        }
    }

    // ================================================================ parts

    // a small section title, like the CyberDeck Menu's
    component Section: Text {
        color: Theme.fgDim
        font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold; font.capitalization: Font.AllUppercase
        font.letterSpacing: 0.6
    }

    component ErrorText: Text {
        visible: text !== ""
        color: Theme.urgent
        font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
    }

    // a round icon button like the CyberDeck Menu's (MenuButton), whose glyph can spin; the label
    // shows below it, since the panel sits under the bar
    component IconBtn: Rectangle {
        id: ib
        property string glyph: ""
        property string tip: ""
        property bool spinning: false
        signal clicked()
        width: 40; height: 40; radius: Theme.r(14)
        color: im.containsMouse ? Theme.accent : Theme.hover
        Behavior on color { ColorAnimation { duration: Motion.ms(140) } }
        Text {
            id: ig
            anchors.centerIn: parent
            text: ib.glyph
            color: im.containsMouse ? Theme.accentFg : Theme.fg
            font.family: Theme.iconFont; font.pixelSize: 15
        }
        RotationAnimation {
            id: spin
            target: ig; property: "rotation"
            from: 0; to: 360; duration: 1000; loops: Animation.Infinite
        }
        readonly property bool go: spinning && Motion.on && visible
        onGoChanged: if (go) spin.restart(); else { spin.stop(); ig.rotation = 0; }
        Rectangle {
            visible: im.containsMouse && ib.tip !== ""
            anchors.top: parent.bottom; anchors.topMargin: 6
            anchors.horizontalCenter: parent.horizontalCenter
            width: tipText.implicitWidth + 14; height: 22; radius: Theme.r(8)
            color: Theme.bgAlt
            border.color: Theme.line
            z: 10
            Text { id: tipText; anchors.centerIn: parent; text: ib.tip; color: Theme.fg
                   font.family: Theme.font; font.pixelSize: 11 }
        }
        MouseArea { id: im; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ib.clicked() }
    }

    // a switch tile: glyph, label, state and a sliding switch
    component Tile: Rectangle {
        id: tile
        property string glyph: ""
        property string label: ""
        property string sub: ""
        property bool on: false
        signal toggled()
        height: 60; radius: Theme.r(16)
        color: on ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
           : tm.containsMouse ? Theme.hover : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.05)
        border.color: on ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45) : "transparent"
        opacity: enabled ? 1 : 0.5
        Behavior on color { ColorAnimation { duration: Motion.ms(180) } }
        Text {
            id: tg
            anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
            width: 20; horizontalAlignment: Text.AlignHCenter
            text: tile.glyph; color: tile.on ? Theme.accent : Theme.fgDim
            font.family: Theme.iconFont; font.pixelSize: 16
            Behavior on color { ColorAnimation { duration: Motion.ms(180) } }
        }
        Column {
            anchors { left: tg.right; leftMargin: 10; right: sw.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            Text { width: parent.width; elide: Text.ElideRight; text: tile.label; color: Theme.fg
                   font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold }
            Text { width: parent.width; elide: Text.ElideRight; text: tile.sub; color: Theme.fgDim
                   font.family: Theme.font; font.pixelSize: 11 }
        }
        Rectangle {                                         // the switch
            id: sw
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            width: 38; height: 22; radius: 11
            color: tile.on ? Theme.accent : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.18)
            Behavior on color { ColorAnimation { duration: Motion.ms(180) } }
            Rectangle {
                width: 16; height: 16; radius: 8
                anchors.verticalCenter: parent.verticalCenter
                x: tile.on ? parent.width - width - 3 : 3
                Behavior on x { Anim { base: 280; kind: "enter" } }
                color: tile.on ? Theme.accentFg : Theme.fg
            }
        }
        MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    enabled: tile.enabled; onClicked: tile.toggled() }
    }

    // a rounded text button; `busy` shows three dots taking turns
    component Btn: Rectangle {
        id: btn
        property string text: ""
        property bool accent: false
        property bool danger: false
        property bool busy: false
        signal clicked()
        width: Math.max(84, label.implicitWidth + 28); height: 32; radius: Theme.r(16)
        color: bm.containsMouse && !busy ? (danger ? Theme.urgent : Theme.accent)
             : accent ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22) : Theme.hover
        Behavior on color { ColorAnimation { duration: Motion.ms(140) } }
        Text {
            id: label
            anchors.centerIn: parent
            opacity: btn.busy ? 0 : 1
            text: btn.text
            color: bm.containsMouse ? Theme.accentFg : btn.danger ? Theme.urgent : btn.accent ? Theme.accent : Theme.fg
            font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold
        }
        Row {
            anchors.centerIn: parent
            spacing: 5
            visible: btn.busy
            Repeater {
                model: 3
                Rectangle {
                    id: dot
                    required property int index
                    width: 6; height: 6; radius: 3; color: Theme.accent
                    opacity: 0.3
                    readonly property bool go: btn.busy && btn.visible
                    onGoChanged: if (go) blink.restart(); else { blink.stop(); opacity = 0.3; }
                    Component.onCompleted: if (go) blink.restart()
                    SequentialAnimation {
                        id: blink
                        loops: Animation.Infinite
                        PauseAnimation { duration: dot.index * 160 }
                        NumberAnimation { target: dot; property: "opacity"; to: 1; duration: 240 }
                        NumberAnimation { target: dot; property: "opacity"; to: 0.3; duration: 240 }
                        PauseAnimation { duration: (2 - dot.index) * 160 }
                    }
                }
            }
        }
        MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    enabled: !btn.busy; onClicked: btn.clicked() }
    }

    // a text field in the menu's style; `secret` hides what you type (the eye shows it)
    component Field: Rectangle {
        id: field
        property string placeholder: ""
        property bool secret: false
        property bool reveal: false
        property alias input: ti
        signal accepted()
        height: 38; radius: Theme.r(14)
        color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.07)
        border.color: ti.activeFocus ? Theme.accent : "transparent"
        Behavior on border.color { ColorAnimation { duration: Motion.ms(160) } }
        TextInput {
            id: ti
            anchors { left: parent.left; leftMargin: 14; right: eye.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            color: Theme.fg
            selectionColor: Theme.accent; selectedTextColor: Theme.accentFg
            font.family: Theme.font; font.pixelSize: 13
            clip: true
            echoMode: field.secret && !field.reveal ? TextInput.Password : TextInput.Normal
            passwordCharacter: "•"
            inputMethodHints: field.secret ? (Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhHiddenText) : Qt.ImhNoPredictiveText
            onAccepted: field.accepted()
            Keys.onEscapePressed: Net.expanded = ""
            Text { visible: ti.text === ""; anchors.verticalCenter: parent.verticalCenter
                   text: field.placeholder; color: Theme.fgDim; font: ti.font }
        }
        Text {
            id: eye
            visible: field.secret
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            width: field.secret ? 16 : 0
            horizontalAlignment: Text.AlignHCenter
            text: field.reveal ? Net.gEyeOff : Net.gEye
            color: Theme.fgDim; font.family: Theme.iconFont; font.pixelSize: 13
            MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                        onClicked: field.reveal = !field.reveal }
        }
    }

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

        // eases in, one after another, each time the panel opens
        property real t: 1
        opacity: t
        transform: Translate { x: (1 - row.t) * 22 }
        SequentialAnimation {
            id: enter
            PropertyAction { target: row; property: "t"; value: 0 }
            PauseAnimation { duration: Motion.ms(80 + Math.min(row.order, 10) * 40) }
            NumberAnimation { target: row; property: "t"; to: 1; duration: Motion.ms(340)
                              easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.enter }
        }
        function play() { if (Motion.ms(340) > 0) enter.restart(); else t = 1; }
        Component.onCompleted: play()
        Connections { target: Net; function onOpened() { row.play(); } }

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
            Field {
                id: pw
                visible: row.needsPassword && !row.isCurrent
                width: parent.width
                placeholder: "Password for " + row.name
                secret: true
                onAccepted: go.clicked()
            }
            Row {
                spacing: 8
                bottomPadding: 8
                Btn {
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
                Btn {
                    visible: row.isCurrent
                    text: "Disconnect"
                    busy: row.busy
                    onClicked: { row.net.disconnect(); Net.expanded = ""; }
                }
                Btn {
                    visible: row.net !== null && row.net.known
                    text: "Forget"; danger: true
                    onClicked: Net.forget(row.net)
                }
                Btn {
                    visible: row.ent && !row.isCurrent
                    text: "Advanced…"
                    onClicked: Net.advanced()
                }
            }
        }
    }
}
