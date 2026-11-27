// Desktop widgets (Settings > Look > Desktop widgets), drawn on the desktop under your windows:
// left - the big clock, weather, now playing, system usage
// right - calendar and a to-do list (saved in ~/.config/cyberdeck/todo.json)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris

Scope {
    id: root
    required property var modelData
    // Settings > Look > "Hide widgets behind windows": shown on an empty workspace only
    readonly property bool covered: {
        if (!Config.widgetsAutoHide) return false;
        const mon = Hyprland.monitorFor(root.modelData);
        const ws = mon ? mon.activeWorkspace : Hyprland.focusedWorkspace;
        return ws !== null && ws.toplevels.values.length > 0;
    }
    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null

    // ------------------------------------------------------------------ left
    PanelWindow {
        id: left
        screen: root.modelData
        visible: Config.widgetsOn && !root.covered
        WlrLayershell.namespace: "cyberdeck-widgets"
        WlrLayershell.layer: WlrLayer.Bottom
        anchors { top: true; left: true }
        margins { top: Theme.barHeight + 50; left: 56 }
        exclusiveZone: 0
        implicitWidth: 460
        implicitHeight: col.implicitHeight + 10
        color: "transparent"

        Column {
            id: col
            spacing: 16
            Reveal { active: left.visible && Popups.welcomeDone; rise: 20; base: 520 }

            // ---- clock ----
            Column {
                id: clock
                visible: Config.widget("clock")
                spacing: 0
                readonly property string hh: Config.clock24h ? Qt.formatTime(Sys.now, "HH")
                                              : Qt.formatTime(Sys.now, "h AP").split(" ")[0].padStart(2, "0")
                readonly property string mm: Qt.formatTime(Sys.now, "mm")

                Row {                                   // split: hours in the accent, minutes plain
                    visible: Config.clockStyle === "split"
                    spacing: 14
                    Text { text: clock.hh; color: Theme.accent
                           font.family: Theme.font; font.pixelSize: 120; font.weight: Font.Black
                           style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.35) }
                    Text { text: clock.mm; color: Theme.fg
                           font.family: Theme.font; font.pixelSize: 120; font.weight: Font.Black
                           style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.35) }
                }
                Column {                                // stacked: hours over minutes
                    visible: Config.clockStyle === "stacked"
                    spacing: -30
                    Text { text: clock.hh; color: Theme.fg
                           font.family: Theme.font; font.pixelSize: 140; font.weight: Font.Black
                           style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.35) }
                    Text { text: clock.mm; color: Theme.accent
                           font.family: Theme.font; font.pixelSize: 140; font.weight: Font.Black
                           style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.35) }
                }
                Row {                                   // classic: 7:45 PM
                    visible: Config.clockStyle === "classic"
                    spacing: 10
                    // ("h" is 12-hour only when AM/PM is in the same format string)
                    readonly property var parts: Config.clock24h ? [Qt.formatTime(Sys.now, "HH:mm"), ""]
                                                                 : Qt.formatTime(Sys.now, "h:mm AP").split(" ")
                    Text { id: big; text: parent.parts[0]; color: Theme.fg
                           font.family: Theme.font; font.pixelSize: 88; font.weight: Font.Light
                           style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.35) }
                    Text { anchors.baseline: big.baseline; text: parent.parts.length > 1 ? parent.parts[1] : ""
                           color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 24; font.weight: Font.Medium }
                }
                Text {
                    x: 6
                    text: Qt.formatDate(Sys.now, "ddd d MMM")
                    color: Theme.fg
                    style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.35)
                    font.family: Theme.font; font.pixelSize: 18; font.weight: Font.DemiBold
                }
            }

            Row {
                spacing: 14
                // ---- weather ----
                GlassCard {
                    visible: Config.widget("weather") && Sys.weatherTemp !== ""
                    width: 150; height: 96
                    Column {
                        anchors.fill: parent; anchors.margins: 14
                        spacing: 2
                        Row {
                            spacing: 8
                            Text { text: Sys.weatherIcon; font.pixelSize: 24 }
                            Text { text: Sys.weatherTemp; color: Theme.fg
                                   font.family: Theme.font; font.pixelSize: 22; font.weight: Font.Bold }
                        }
                        Text { width: 122; elide: Text.ElideRight; text: Sys.weatherDesc; color: Theme.fgDim
                               font.family: Theme.font; font.pixelSize: 12 }
                        Text { width: 122; elide: Text.ElideRight; text: Sys.weatherPlace; color: Theme.fgDim
                               font.family: Theme.font; font.pixelSize: 11 }
                    }
                }
                // ---- music ----
                GlassCard {
                    visible: Config.widget("music") && root.player !== null && root.player.trackTitle !== ""
                    width: 250; height: 96
                    Row {
                        anchors.fill: parent; anchors.margins: 14
                        spacing: 12
                        Rectangle {
                            width: 68; height: 68; radius: Theme.r(14); clip: true
                            color: Theme.hover
                            anchors.verticalCenter: parent.verticalCenter
                            Image { anchors.fill: parent; source: root.player ? root.player.trackArtUrl : ""
                                    fillMode: Image.PreserveAspectCrop }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 140; spacing: 6
                            Text { width: parent.width; elide: Text.ElideRight; text: root.player ? root.player.trackTitle : ""
                                   color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold }
                            Text { width: parent.width; elide: Text.ElideRight; text: root.player ? root.player.trackArtist : ""
                                   color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 12 }
                            Row {
                                spacing: 18
                                BarText { icon: true; text: ""; onClicked: root.player.previous() }
                                BarText { icon: true; accent: true; text: root.player && root.player.isPlaying ? "" : ""
                                          onClicked: root.player.togglePlaying() }
                                BarText { icon: true; text: ""; onClicked: root.player.next() }
                            }
                        }
                    }
                }
            }

            // ---- system usage ----
            GlassCard {
                visible: Config.widget("stats")
                width: Config.statsStyle === "rings" ? 300 : 290
                height: Config.statsStyle === "rings" ? 110 : 140
                Column {
                    visible: Config.statsStyle !== "rings"
                    anchors.centerIn: parent
                    spacing: 10
                    StatBar { label: "CPU"; value: Sys.cpu }
                    StatBar { label: "Memory"; value: Sys.mem }
                    StatBar { label: "Disk"; value: Sys.disk }
                }
                Row {
                    visible: Config.statsStyle === "rings"
                    anchors.centerIn: parent
                    spacing: 14
                    Ring { value: Sys.cpu; label: "CPU"; size: 78; thickness: 7 }
                    Ring { value: Sys.mem; label: "RAM"; size: 78; thickness: 7 }
                    Ring { value: Sys.disk; label: "Disk"; size: 78; thickness: 7 }
                }
            }
        }
    }

    // ------------------------------------------------------------------ right
    PanelWindow {
        id: right
        screen: root.modelData
        visible: Config.widgetsOn && !root.covered && (Config.widget("calendar") || Config.widget("todo"))
        WlrLayershell.namespace: "cyberdeck-widgets"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand     // typing a to-do
        anchors { top: true; right: true }
        margins { top: Theme.barHeight + 50; right: 56 }
        exclusiveZone: 0
        implicitWidth: 260
        implicitHeight: rcol.implicitHeight + 10
        color: "transparent"

        Column {
            id: rcol
            spacing: 16
            Reveal { active: right.visible && Popups.welcomeDone; rise: 20; base: 600 }

            GlassCard {
                visible: Config.widget("calendar")
                width: 260; height: cal.implicitHeight + 28
                MonthGrid { id: cal; anchors.centerIn: parent; cell: 32 }
            }

            GlassCard {
                id: todo
                visible: Config.widget("todo")
                width: 260; height: tcol.implicitHeight + 28
                property var items: []

                FileView {
                    id: todoFile
                    path: Quickshell.env("HOME") + "/.config/cyberdeck/todo.json"
                    printErrors: false
                    onLoaded: { try { todo.items = JSON.parse(text()); } catch (e) { todo.items = []; } }
                }
                function save(list) {
                    todo.items = list;
                    todoFile.setText(JSON.stringify(list));
                }

                Column {
                    id: tcol
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.top: parent.top; anchors.margins: 14
                    spacing: 6
                    Text { text: "To do"; color: Theme.fg
                           font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Bold }
                    Repeater {
                        model: todo.items
                        Row {
                            id: task
                            required property var modelData
                            required property int index
                            spacing: 10
                            width: tcol.width
                            Rectangle {               // tick box: click to mark done
                                width: 18; height: 18; radius: Theme.r(9)
                                anchors.verticalCenter: parent.verticalCenter
                                color: task.modelData.done ? Theme.accent : "transparent"
                                border.color: task.modelData.done ? Theme.accent : Theme.fgDim
                                border.width: 1.5
                                Text { anchors.centerIn: parent; visible: task.modelData.done; text: ""
                                       color: Theme.accentFg; font.family: Theme.iconFont; font.pixelSize: 10 }
                                MouseArea {
                                    anchors.fill: parent; anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const l = todo.items.slice();
                                        l[task.index] = { text: task.modelData.text, done: !task.modelData.done };
                                        todo.save(l);
                                    }
                                }
                            }
                            Text {
                                width: parent.width - 52
                                anchors.verticalCenter: parent.verticalCenter
                                elide: Text.ElideRight
                                text: task.modelData.text
                                color: task.modelData.done ? Theme.fgDim : Theme.fg
                                font.strikeout: task.modelData.done
                                font.family: Theme.font; font.pixelSize: 13
                            }
                            BarText {                 // remove
                                icon: true; dim: true; text: ""
                                font.pixelSize: 11
                                onClicked: { const l = todo.items.slice(); l.splice(task.index, 1); todo.save(l); }
                            }
                        }
                    }
                    Rectangle {
                        width: tcol.width; height: 32; radius: Theme.r(10)
                        color: Theme.hover
                        TextInput {
                            id: entry
                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.fg
                            font.family: Theme.font; font.pixelSize: 13
                            clip: true
                            onAccepted: {
                                if (text.trim() === "") return;
                                todo.save(todo.items.concat([{ text: text.trim(), done: false }]));
                                text = "";
                            }
                            Keys.onEscapePressed: focus = false
                        }
                        Text {
                            anchors.left: parent.left; anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            visible: entry.text === "" && !entry.activeFocus
                            text: "Add a task…"
                            color: Theme.fgDim
                            font.family: Theme.font; font.pixelSize: 13
                        }
                    }
                }
            }
        }
    }
}
