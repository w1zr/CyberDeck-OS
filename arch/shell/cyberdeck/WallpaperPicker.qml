// Wallpaper picker (Super+W): a carousel of tall cards, the one in the middle larger.
// Search by name, show All / Pictures / Live, Shuffle picks one at random.
// Left/Right or the mouse wheel move, Enter or a click on the middle card sets it, Esc closes.
// Your own pictures and videos: ~/Pictures/Wallpapers (or Settings > Wallpaper > Add).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: wp
    visible: Popups.wallpapersOpen
    WlrLayershell.namespace: "cyberdeck-shell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: -1
    color: "transparent"

    property var all: []            // [{kind, name, file, thumb, current}]
    property string filter: "all"   // all | picture | live
    property string query: ""
    readonly property var shown: all.filter(w => (filter === "all" || w.kind === filter)
                                         && (query === "" || w.name.toLowerCase().includes(query.toLowerCase())))

    function close() { Popups.wallpapersOpen = false; }
    function pretty(n) { return n.replace(/[-_]/g, " ").replace(/\b\w/g, c => c.toUpperCase()); }
    function apply(w) {
        if (!w) return;
        Quickshell.execDetached(["cyberdeck-wallpaper", w.file]);
        close();
    }

    Process {
        id: lister
        command: ["cyberdeck-wallpaper", "--list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    const p = line.split("\t");
                    if (p.length < 4) continue;
                    out.push({ kind: p[0].replace("*", ""), current: p[0].endsWith("*"),
                               name: p[1], file: p[2], thumb: p[3] });
                }
                wp.all = out;
                const i = wp.shown.findIndex(w => w.current);
                list.currentIndex = Math.max(0, i);
                list.positionViewAtIndex(list.currentIndex, ListView.Center);
            }
        }
    }
    onVisibleChanged: if (visible) { query = ""; search.text = ""; filter = "all"; lister.running = true;
                                     list.forceActiveFocus(); }

    Rectangle {
        anchors.fill: parent
        color: Config.blurOn ? Qt.rgba(0, 0, 0, 0.55) : Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.94)
        MouseArea { anchors.fill: parent; onClicked: wp.close() }
    }

    Item {
        id: body
        anchors.fill: parent
        Reveal { active: wp.visible; rise: 24; from: 0.97; base: 420 }

        Row {                                       // search, filters, shuffle, close
            id: tools
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: list.top
            anchors.bottomMargin: 34
            spacing: 10

            Rectangle {
                width: 280; height: 40; radius: Theme.r(20)
                color: Theme.panel; border.color: search.activeFocus ? Theme.accent : Theme.line
                Row {
                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                    spacing: 8
                    Text { anchors.verticalCenter: parent.verticalCenter; text: ""; color: Theme.fgDim
                           font.family: Theme.iconFont; font.pixelSize: 13 }
                    TextInput {
                        id: search
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 30
                        color: Theme.fg
                        font.family: Theme.font; font.pixelSize: 14
                        clip: true
                        onTextChanged: { wp.query = text; list.currentIndex = 0; }
                        Keys.onEscapePressed: wp.close()
                        Keys.onDownPressed: list.forceActiveFocus()
                        onAccepted: wp.apply(wp.shown[list.currentIndex])
                        Text { visible: search.text === "" && !search.activeFocus
                               anchors.verticalCenter: parent.verticalCenter
                               text: "Search wallpapers"; color: Theme.fgDim
                               font.family: Theme.font; font.pixelSize: 14 }
                    }
                }
            }
            Repeater {
                model: [{ id: "all", label: "All" }, { id: "picture", label: "Pictures" }, { id: "live", label: "Live" }]
                Rectangle {
                    required property var modelData
                    readonly property bool on: wp.filter === modelData.id
                    width: chipLabel.implicitWidth + 28; height: 40; radius: Theme.r(20)
                    color: on ? Theme.accent : Theme.surface
                    border.color: on ? Theme.accent : Theme.line
                    Behavior on color { ColorAnimation { duration: Motion.ms(160) } }
                    Text { id: chipLabel; anchors.centerIn: parent; text: modelData.label
                           color: parent.on ? Theme.accentFg : Theme.fg
                           font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: { wp.filter = modelData.id; list.currentIndex = 0; } }
                }
            }
            Rectangle {                              // colours from the wallpaper (on/off)
                id: matchChip
                property bool on: false
                width: matchRow.implicitWidth + 28; height: 40; radius: Theme.r(20)
                color: on ? Theme.accent : Theme.panel
                border.color: on ? Theme.accent : Theme.line
                Row {
                    id: matchRow; anchors.centerIn: parent; spacing: 8
                    Glyph { width: 16; height: 40; text: "\udb80\udfd8"; size: 15        // palette
                            color: matchChip.on ? Theme.accentFg : Theme.fg }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: "Match colours"
                           color: matchChip.on ? Theme.accentFg : Theme.fg
                           font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { matchChip.on = !matchChip.on;
                                         Quickshell.execDetached(["cyberdeck-theme", matchChip.on ? "wallpaper" : "midnight"]); } }
                FileView {
                    path: Quickshell.env("HOME") + "/.config/cyberdeck/theme"
                    watchChanges: true; printErrors: false
                    onFileChanged: reload()
                    onLoaded: matchChip.on = text().trim() === "wallpaper"
                }
            }
            Rectangle {                              // shuffle
                width: 40; height: 40; radius: Theme.r(20)
                color: Theme.panel; border.color: Theme.line
                Glyph { anchors.fill: parent; text: ""; color: Theme.fg; size: 14 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: if (wp.shown.length) wp.apply(wp.shown[Math.floor(Math.random() * wp.shown.length)]) }
            }
            Rectangle {                              // close
                width: 40; height: 40; radius: Theme.r(20)
                color: Theme.panel; border.color: Theme.line
                Glyph { anchors.fill: parent; text: ""; color: Theme.fg; size: 14 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: wp.close() }
            }
        }

        ListView {
            id: list
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -10
            width: parent.width
            height: 420
            orientation: ListView.Horizontal
            spacing: 18
            model: wp.shown
            focus: true
            clip: false
            highlightRangeMode: ListView.StrictlyEnforceRange
            preferredHighlightBegin: width / 2 - 140
            preferredHighlightEnd: width / 2 + 140
            highlightMoveDuration: Motion.ms(320)
            Keys.onEscapePressed: wp.close()
            Keys.onReturnPressed: wp.apply(wp.shown[currentIndex])
            Keys.onEnterPressed: wp.apply(wp.shown[currentIndex])
            Keys.onUpPressed: search.forceActiveFocus()
            Keys.onPressed: event => {
                if (event.text !== "" && event.text.trim() !== "" && !(event.modifiers & Qt.ControlModifier)) {
                    search.forceActiveFocus(); search.text += event.text; event.accepted = true;
                }
            }

            delegate: Item {
                id: card
                required property var modelData
                required property int index
                readonly property bool isCurrent: ListView.isCurrentItem
                width: isCurrent ? 280 : 150
                height: list.height
                Behavior on width { Anim { base: 300; kind: "enter" } }

                Rectangle {
                    id: frame
                    anchors.centerIn: parent
                    width: parent.width
                    height: card.isCurrent ? 400 : 330
                    radius: Theme.r(22)
                    color: Theme.surfaceAlt
                    border.width: card.isCurrent ? 2 : 0
                    border.color: Theme.accent
                    clip: true
                    Behavior on height { Anim { base: 300; kind: "enter" } }

                    Image {
                        anchors.fill: parent
                        anchors.margins: card.isCurrent ? 2 : 0
                        source: card.modelData.thumb !== "" ? "file://" + card.modelData.thumb : ""
                        sourceSize: Qt.size(560, 400)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        smooth: true
                        opacity: card.isCurrent ? 1 : 0.72
                        Behavior on opacity { Anim { base: 240 } }
                    }
                    Glyph {                            // a video without a still
                        visible: card.modelData.thumb === ""
                        anchors.fill: parent
                        text: ""; color: Theme.fgDim
                        size: 34
                    }
                    Rectangle {                       // "Live" badge
                        visible: card.modelData.kind === "live"
                        anchors.top: parent.top; anchors.left: parent.left; anchors.margins: 12
                        width: liveText.implicitWidth + 18; height: 24; radius: Theme.r(12)
                        color: Qt.rgba(0, 0, 0, 0.55)
                        Text { id: liveText; anchors.centerIn: parent; text: "  Live"; color: "white"
                               font.family: Theme.iconFont; font.pixelSize: 11 }
                    }
                    Rectangle {                       // "Current" badge
                        visible: card.modelData.current
                        anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 12
                        width: 24; height: 24; radius: Theme.r(12)
                        color: Theme.accent
                        Glyph { anchors.fill: parent; text: ""; color: Theme.accentFg; size: 11 }
                    }
                }
                MouseArea {
                    anchors.fill: frame
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.isCurrent ? wp.apply(card.modelData) : list.currentIndex = card.index
                }
            }

            WheelHandler {
                onWheel: event => {
                    if (event.angleDelta.y < 0 || event.angleDelta.x < 0) list.incrementCurrentIndex();
                    else list.decrementCurrentIndex();
                }
            }
        }

        Column {                                     // name + set button under the middle card
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: list.bottom
            anchors.topMargin: 18
            spacing: 12
            readonly property var cur: wp.shown.length > 0 ? wp.shown[list.currentIndex] : null
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: parent.cur ? wp.pretty(parent.cur.name) : "No wallpapers match"
                color: Theme.fg
                font.family: Theme.font; font.pixelSize: 17; font.weight: Font.Bold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: wp.shown.length > 0 ? (list.currentIndex + 1) + " of " + wp.shown.length
                                            + (parent.cur && parent.cur.kind === "live" ? "  ·  moving wallpaper" : "")
                                          : ""
                color: Theme.fgDim
                font.family: Theme.font; font.pixelSize: 12
            }
            Row {                                   // CyberDeck's own wallpapers: pick the line colour
                id: dots
                anchors.horizontalCenter: parent.horizontalCenter
                readonly property var cur: parent.cur
                visible: cur !== null && cur.kind === "picture" && cur.file.indexOf("/usr/share/backgrounds/cyberdeck/") === 0
                spacing: 8
                Text { anchors.verticalCenter: parent.verticalCenter; text: "Colour"; color: Theme.fgDim
                       font.family: Theme.font; font.pixelSize: 12 }
                Repeater {
                    model: ["#ffffff", "theme", "#6ea8ff", "#22d3ee", "#a78bfa", "#f472b6", "#f87171",
                            "#fb923c", "#facc15", "#4ade80"]
                    Rectangle {
                        required property var modelData
                        readonly property color col: modelData === "theme" ? Theme.accent : modelData
                        width: 22; height: 22; radius: Theme.r(11)
                        color: col
                        border.width: dm.containsMouse ? 3 : 1
                        border.color: dm.containsMouse ? Theme.fg : Theme.line
                        Glyph { visible: modelData === "theme"; anchors.fill: parent; text: "\udb80\udfd8"   // palette
                                color: Theme.accentFg; size: 12 }
                        MouseArea {
                            id: dm
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const hex = "#" + parent.col.toString().slice(1, 7);
                                const name = dots.cur.file.split("/").pop().replace(/\.png$/, "");
                                Quickshell.execDetached(["cyberdeck-wallpaper", "--recolor", name, hex]);
                                wp.close();
                            }
                        }
                    }
                }
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: parent.cur !== null
                width: setText.implicitWidth + 36; height: 40; radius: Theme.r(20)
                color: setArea.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent
                Text { id: setText; anchors.centerIn: parent; text: "Set as wallpaper"; color: Theme.accentFg
                       font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Bold }
                MouseArea { id: setArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: wp.apply(parent.parent.cur) }
            }
        }
    }
}
