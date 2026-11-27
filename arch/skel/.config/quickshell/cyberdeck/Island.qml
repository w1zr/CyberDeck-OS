// The dynamic island: the bar's centre grows into a card when something happens, then shrinks
// back into the bar.
//   volume  the level, while you change it (keys, scroll on the bar, any app)
//   music   the song, cover and controls, when the track changes (or the bar's music note)
// Settings > Bar and dock > Dynamic island turns each one on or off.
// The window keeps one size; only the drawn shape grows, so nothing resizes on every frame.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris

PanelWindow {
    id: island
    required property var modelData
    screen: modelData

    readonly property bool bottom: Config.barPosition === "bottom"
    // "" (folded into the bar), "volume" or "music"
    property string mode: ""
    readonly property bool open: mode !== ""

    WlrLayershell.namespace: "cyberdeck-island"
    WlrLayershell.layer: WlrLayer.Overlay
    anchors { top: !bottom; bottom: bottom }
    margins { top: bottom ? 0 : (Config.barStyle === "flat" || Config.barStyle === "notch" ? 0 : Theme.gap)
              bottom: bottom ? Theme.gap : 0 }
    // sit over the bar, not below the space it keeps (setting exclusiveZone would undo this)
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 460
    implicitHeight: 104
    color: "transparent"
    visible: Config.islandVolume || Config.islandMusic
    // only the card takes the pointer, and only while it is out
    mask: Region { item: card.visible && island.open ? card : nothing }
    Item { id: nothing; width: 0; height: 0 }

    // ---------- what the island listens to ----------
    property bool ready: false                   // ignore the first readings after start-up
    Timer { running: true; interval: 2500; onTriggered: island.ready = true }

    PwObjectTracker { objects: [ Pipewire.defaultAudioSink ] }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
    onVolumeChanged: show("volume")
    onMutedChanged: show("volume")

    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    readonly property string track: player ? player.trackTitle : ""
    onTrackChanged: if (track !== "") show("music")
    Connections {
        target: Popups
        function onIslandRequestChanged() {
            if (Popups.islandRequest !== "") { island.show(Popups.islandRequest, true); Popups.islandRequest = ""; }
        }
    }

    function show(what, asked) {
        if (!asked && !ready) return;
        if (what === "volume" && !Config.islandVolume) return;
        if (what === "music" && (!Config.islandMusic || !player)) return;
        if (mode === "music" && what === "volume" && cardHover.hovered) return;   // reading the song
        mode = what;
        closeTimer.interval = what === "volume" ? 1600 : 4200;
        closeTimer.restart();
    }
    Timer { id: closeTimer; onTriggered: if (!cardHover.hovered) island.mode = "" }

    // ---------- the card ----------
    readonly property size full: mode === "music" ? Qt.size(420, 88) : Qt.size(330, Theme.barHeight + 12)
    Rectangle {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: island.bottom ? undefined : parent.top
        anchors.bottom: island.bottom ? parent.bottom : undefined
        // folded: the size of the bar's centre; open: the card
        width: island.open ? island.full.width : 150
        height: island.open ? island.full.height : Theme.barHeight
        radius: Math.min(height / 2, Theme.r(island.mode === "music" ? 26 : 22))
        visible: island.open || widthAnim.running || heightAnim.running
        opacity: island.open ? 1 : 0
        color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.985)   // solid: the bar is right under it
        border.width: 1
        border.color: Theme.edge
        clip: true
        Behavior on width { Anim { id: widthAnim; base: 420; kind: island.open ? "enter" : "exit" } }
        Behavior on height { Anim { id: heightAnim; base: 420; kind: island.open ? "enter" : "exit" } }
        Behavior on opacity { Anim { base: island.open ? 140 : 320; kind: "standard" } }

        HoverHandler {
            id: cardHover
            onHoveredChanged: if (!hovered && island.open) closeTimer.restart()
        }

        // volume
        Row {
            id: volRow
            anchors.centerIn: parent
            spacing: 14
            opacity: island.mode === "volume" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { Anim { base: 220 } }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: island.muted ? "󰝟" : island.volume > 0.6 ? "󰕾" : island.volume > 0.25 ? "󰖀" : "󰕿"
                color: Theme.accent
                font.family: Theme.iconFont; font.pixelSize: 20
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 190; height: 8; radius: 4
                color: Theme.hover
                Rectangle {
                    width: parent.width * Math.min(1, island.muted ? 0 : island.volume)
                    height: parent.height; radius: 4
                    color: Theme.accent
                    Behavior on width { Anim { base: 160 } }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: 40
                text: island.muted ? "Off" : Math.round(island.volume * 100) + "%"
                color: Theme.fg
                font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold
            }
        }

        // music
        Item {
            anchors.fill: parent
            anchors.margins: 12
            opacity: island.mode === "music" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { Anim { base: 260 } }

            Rectangle {                    // (not ClippingRectangle: its shader can't draw in software)
                id: art
                clip: true
                width: 64; height: 64
                anchors.verticalCenter: parent.verticalCenter
                radius: Theme.r(16)
                color: Theme.hover
                Image {
                    id: cover
                    anchors.fill: parent
                    source: island.player && island.player.trackArtUrl ? island.player.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                }
                Text {
                    anchors.centerIn: parent
                    visible: cover.status !== Image.Ready     // no cover: a music note
                    text: "󰎆"
                    color: Theme.accent
                    font.family: Theme.iconFont; font.pixelSize: 26
                }
            }
            Column {
                anchors.left: art.right; anchors.leftMargin: 14
                anchors.right: controls.left; anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: island.track
                    color: Theme.fg
                    font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Bold
                }
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: island.player ? island.player.trackArtist : ""
                    color: Theme.fgDim
                    font.family: Theme.font; font.pixelSize: 12
                }
            }
            Row {
                id: controls
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                Repeater {
                    model: [
                        { glyph: "󰒮", act: "previous" },
                        { glyph: island.player && island.player.isPlaying ? "󰏤" : "󰐊", act: "toggle" },
                        { glyph: "󰒭", act: "next" }
                    ]
                    Rectangle {
                        required property var modelData
                        width: 34; height: 34; radius: 17
                        color: modelData.act === "toggle" ? Theme.accent : (b.containsMouse ? Theme.hover : "transparent")
                        Text {
                            anchors.centerIn: parent
                            text: parent.modelData.glyph
                            color: parent.modelData.act === "toggle" ? Theme.accentFg : Theme.fg
                            font.family: Theme.iconFont; font.pixelSize: 17
                        }
                        MouseArea {
                            id: b
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const p = island.player;
                                if (!p) return;
                                if (parent.modelData.act === "toggle") p.togglePlaying();
                                else if (parent.modelData.act === "next") p.next();
                                else p.previous();
                            }
                        }
                    }
                }
            }
        }
    }
}
