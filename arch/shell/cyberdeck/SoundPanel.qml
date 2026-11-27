// The sound panel (the bar's volume icon, or `qs -c cyberdeck ipc call sound toggle`): output
// volume, mute and device, microphone volume, mute and device, and each app's volume, with live
// level meters. The state lives in Snd.qml. "Advanced…" opens pavucontrol for sound-card
// profiles (e.g. HDMI or analog), ports and sending one app to another device.
import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire

SidePanel {
    id: panel
    open: Popups.soundOpen
    onCloseRequested: Popups.soundOpen = false
    onEscapePressed: Snd.expanded !== "" ? Snd.expanded = "" : Popups.soundOpen = false

    // what is playing / being heard right now, only while the panel is open
    PwNodePeakMonitor { id: outPeak; node: Snd.output; enabled: panel.open && Snd.output !== null }
    PwNodePeakMonitor { id: inPeak; node: Snd.input; enabled: panel.open && Snd.input !== null }

    PanelHeader {
        glyph: Snd.volGlyph(Snd.output)
        title: "Sound"
        subtitle: Snd.output ? Snd.label(Snd.output) : "No output device"
        PanelIconButton { glyph: Snd.gSliders; tip: "Advanced…"; onClicked: Snd.advanced() }
    }

    // ---- output
    PanelSection { text: "Output" }
    Device {
        node: Snd.output
        list: Snd.outputs
        kind: "out"
        level: outPeak.peak
        empty: "No output device"
    }

    // ---- input
    PanelSection { text: "Microphone" }
    Device {
        node: Snd.input
        list: Snd.inputs
        kind: "in"
        level: inPeak.peak
        empty: "No microphone"
    }

    // ---- apps
    PanelSection { text: "Apps"; visible: Snd.streams.length > 0 }
    ListView {
        id: apps
        visible: Snd.streams.length > 0
        width: parent.width
        height: Math.min(contentHeight, Math.max(64, panel.height - 40 - y - 70))
        spacing: 6
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Snd.streams }
        delegate: AppRow {
            required property var modelData
            required property int index
            width: apps.width
            node: modelData
            order: index
        }
        displaced: Transition { Anim { properties: "y"; base: 260 } }
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.ms(240) } }
    }
    Text {
        visible: Snd.streams.length === 0
        width: parent.width
        text: "Apps playing sound show up here, each with its own volume."
        wrapMode: Text.Wrap
        color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 12
    }

    PanelLink { text: "Advanced…   profiles, ports, per-app devices"; onClicked: Snd.advanced() }

    // ================================================================ parts

    // the device in use: mute, name (click for the others), volume with a live meter, the list
    component Device: Rectangle {
        id: dev
        property var node: null
        property var list: []
        property string kind: "out"
        property real level: 0
        property string empty: ""
        readonly property bool open: Snd.expanded === kind
        readonly property bool isIn: kind === "in"
        readonly property bool mute: Snd.muted(node)

        width: parent ? parent.width : 0
        height: 92 + (open ? choices.implicitHeight + 8 : 0)
        Behavior on height { Anim { base: 240 } }
        radius: Theme.r(16)
        clip: true
        color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.05)
        PanelStagger { id: st; order: dev.isIn ? 1 : 0 }
        Connections { target: Snd; function onOpened() { st.play(); } }

        Text {
            visible: dev.node === null
            anchors.centerIn: parent
            text: dev.empty
            color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 13
        }
        Item {
            visible: dev.node !== null
            width: parent.width; height: 92
            Rectangle {                                     // mute
                id: muteBtn
                x: 14; y: 14
                width: 36; height: 36; radius: Theme.r(12)
                color: mm.containsMouse ? Theme.hover : dev.mute ? Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, 0.16)
                                                               : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                Behavior on color { ColorAnimation { duration: Motion.ms(160) } }
                Text {
                    anchors.centerIn: parent
                    text: dev.isIn ? (dev.mute ? Snd.gMicOff : Snd.gMic) : Snd.volGlyph(dev.node)
                    color: dev.mute ? Theme.urgent : Theme.accent
                    font.family: Theme.iconFont; font.pixelSize: 15
                }
                MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: Snd.toggleMute(dev.node) }
            }
            Item {                                          // name: click for the other devices
                id: nameBox
                anchors { left: muteBtn.right; leftMargin: 12; right: pct.left; rightMargin: 8 }
                y: 14; height: 36
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: Snd.label(dev.node)
                        color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold
                    }
                    Row {
                        spacing: 6
                        visible: dev.list.length > 1
                        Text { text: dev.list.length + (dev.isIn ? " microphones" : " outputs")
                               color: nm.containsMouse || dev.open ? Theme.accent : Theme.fgDim
                               font.family: Theme.font; font.pixelSize: 11 }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Snd.gChevron; color: nm.containsMouse || dev.open ? Theme.accent : Theme.fgDim
                            font.family: Theme.iconFont; font.pixelSize: 8
                            rotation: dev.open ? 180 : 0
                            Behavior on rotation { Anim { base: 220 } }
                        }
                    }
                }
                MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true; enabled: dev.list.length > 1
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Snd.expanded = dev.open ? "" : dev.kind }
            }
            Text {
                id: pct
                anchors { right: parent.right; rightMargin: 16 }
                y: 22
                text: dev.mute ? "Muted" : Math.round(Snd.vol(dev.node) * 100) + "%"
                color: dev.mute ? Theme.urgent : Theme.fgDim
                font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
            }
            PanelSlider {
                x: 16; y: 60; width: parent.width - 32
                value: Snd.vol(dev.node)
                level: dev.mute ? 0 : dev.level
                dim: dev.mute
                onMoved: v => Snd.setVol(dev.node, v)
            }
        }
        Column {                                            // the other devices
            id: choices
            x: 10; y: 92; width: parent.width - 20
            spacing: 2
            opacity: dev.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Motion.ms(180) } }
            Repeater {
                model: dev.open ? dev.list : []
                Rectangle {
                    id: choice
                    required property var modelData
                    required property int index
                    readonly property bool cur: modelData === dev.node
                    width: choices.width; height: 38; radius: Theme.r(12)
                    color: cur ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14) : cm.containsMouse ? Theme.hover : "transparent"
                    PanelStagger { order: choice.index; shift: 14 }
                    Text {
                        id: cg
                        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                        width: 18; horizontalAlignment: Text.AlignHCenter
                        text: dev.isIn ? Snd.gMic : Snd.deviceGlyph(choice.modelData)
                        color: choice.cur ? Theme.accent : Theme.fgDim
                        font.family: Theme.iconFont; font.pixelSize: 13
                    }
                    Text {
                        anchors { left: cg.right; leftMargin: 10; right: tick.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideRight
                        text: Snd.label(choice.modelData)
                        color: Theme.fg; font.family: Theme.font; font.pixelSize: 12
                        font.weight: choice.cur ? Font.Bold : Font.Normal
                    }
                    Text {
                        id: tick
                        visible: choice.cur
                        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        text: Snd.gCheck; color: Theme.accent
                        font.family: Theme.iconFont; font.pixelSize: 12
                    }
                    MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: dev.isIn ? Snd.useInput(choice.modelData) : Snd.useOutput(choice.modelData) }
                }
            }
        }
    }

    // one app playing sound: its icon, name, what it plays, mute and volume
    component AppRow: Rectangle {
        id: app
        property var node: null
        property int order: 0
        readonly property bool mute: Snd.muted(node)
        height: 62; radius: Theme.r(14)
        color: am.containsMouse ? Theme.hover : "transparent"
        Behavior on color { ColorAnimation { duration: Motion.ms(140) } }
        PanelStagger { id: ast; order: app.order + 2 }
        Connections { target: Snd; function onOpened() { ast.play(); } }
        MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }

        IconImage {
            id: icon
            x: 12; y: 10
            implicitSize: 30
            source: Snd.appIcon(app.node)
            opacity: app.mute ? 0.45 : 1
        }
        Column {
            anchors { left: icon.right; leftMargin: 12; right: appMute.left; rightMargin: 8 }
            y: 8
            Text { width: parent.width; elide: Text.ElideRight; text: Snd.appName(app.node)
                   color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold }
            Text { width: parent.width; elide: Text.ElideRight; visible: text !== ""; text: Snd.appDetail(app.node)
                   color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 11 }
        }
        Text {
            id: appMute
            anchors { right: parent.right; rightMargin: 14 }
            y: 10
            text: app.mute ? Snd.gMute : Math.round(Snd.vol(app.node) * 100) + "%"
            color: app.mute ? Theme.urgent : amm.containsMouse ? Theme.accent : Theme.fgDim
            font.family: app.mute ? Theme.iconFont : Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
            MouseArea { id: amm; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor; onClicked: Snd.toggleMute(app.node) }
        }
        PanelSlider {
            anchors { left: icon.right; leftMargin: 12; right: parent.right; rightMargin: 14 }
            y: 36
            value: Snd.vol(app.node)
            dim: app.mute
            onMoved: v => Snd.setVol(app.node, v)
        }
    }
}
