// The CyberDeck chooser: a list to pick from, in CyberDeck's style. Scripts use it through
// `cyberdeck-dmenu` (a drop-in for `rofi -dmenu`): the power menu, the shortcut list, the
// clipboard history, the security tools, the theme picker. cyberdeck-dmenu writes the choices
// to a folder and calls `qs -c cyberdeck ipc call picker open <folder>`; the answer goes back
// through the fifo <folder>/out ("OK<tab>line" or "CANCEL").
//   <folder>/in     one choice per line (rofi's "text\0icon\x1f/path" works for pictures)
//   <folder>/meta   line 1: title, line 2: message, line 3: flags (markup, icons, nocustom)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: picker
    visible: open
    WlrLayershell.namespace: "cyberdeck-shell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: -1
    color: "transparent"

    property bool open: false
    property string dir: ""
    property string title: ""
    property string message: ""
    property bool markup: false
    property bool icons: false
    property var items: []                  // { raw, text, plain, icon }
    property string query: ""
    property int current: 0
    property bool answered: false

    // the glyph next to the title: a few well-known pickers get their own
    readonly property string glyph: /power/i.test(title) ? "" : /key/i.test(title) ? ""
                                    : /clip/i.test(title) ? "" : /theme/i.test(title) ? ""
                                    : /secur/i.test(title) ? "" : /wallpaper/i.test(title) ? "" : ""

    readonly property var shown: {
        const q = query.trim().toLowerCase();
        if (!q) return items;
        return items.filter(x => x.plain.toLowerCase().includes(q));
    }
    onShownChanged: current = 0

    IpcHandler {
        target: "picker"
        function open(folder: string): void {
            if (picker.open && !picker.answered) picker.reply("CANCEL");
            picker.dir = folder;
            picker.answered = false;
            picker.query = "";
            search.text = "";
            meta.path = "";
            inFile.path = "";
            meta.path = folder + "/meta";
            inFile.path = folder + "/in";
        }
    }
    FileView {
        id: meta
        printErrors: false
        onLoaded: {
            const l = text().split("\n");
            picker.title = l[0] || "";
            picker.message = l[1] || "";
            const flags = l[2] || "";
            picker.markup = flags.includes("markup");
            picker.icons = flags.includes("icons");
        }
    }
    FileView {
        id: inFile
        printErrors: false
        onLoaded: {
            const out = [];
            for (const raw of text().split("\n")) {
                if (raw === "") continue;
                const parts = raw.split("\u001eicon\u001f");     // (cyberdeck-dmenu turns rofi's \0 into \x1e)
                const text = parts[0];
                const plain = text.replace(/<[^>]*>/g, "").replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">");
                out.push({ raw: raw, text: text, plain: plain, icon: parts.length > 1 ? parts[1] : "" });
            }
            picker.items = out;
            picker.current = 0;
            picker.open = true;
            search.forceActiveFocus();
        }
    }

    // answer through the fifo, then close
    function reply(answer) {
        if (answered || dir === "") return;
        answered = true;
        writer.command = ["sh", "-c", "printf '%s\\n' \"$1\" > \"$2\"", "sh", answer, dir + "/out"];
        writer.running = true;
        open = false;
    }
    function choose(i) {
        const list = shown;
        if (i >= 0 && i < list.length) reply("OK\t" + list[i].text);
    }
    Process { id: writer }

    // rofi markup -> what Qt's StyledText shows (<span alpha> becomes a dimmer colour)
    function styled(t) {
        return t.replace(/<span alpha="[0-9]+%">/g, "<font color=\"" + Theme.fgDim + "\">").replace(/<\/span>/g, "</font>");
    }

    MouseArea { anchors.fill: parent; onClicked: picker.reply("CANCEL") }
    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.35); opacity: picker.open ? 1 : 0
                Behavior on opacity { Anim { base: 220 } } }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: picker.icons ? Math.min(parent.width - 80, 900) : Math.min(parent.width - 80, 620)
        height: Math.min(parent.height - 140, 96 + (picker.message ? 22 : 0) + 64
                         + (picker.icons ? Math.ceil(Math.max(1, picker.shown.length) / 3) * 170
                                         : Math.max(1, Math.min(picker.shown.length, 10)) * 44))
        radius: Theme.r(26)
        color: Theme.panel
        border.color: Theme.edge
        border.width: 1
        clip: true
        MouseArea { anchors.fill: parent }          // clicks inside don't close it
        Reveal { active: picker.open; rise: 18; from: 0.95; base: 380 }
        Behavior on height { Anim { base: 220 } }

        Column {
            id: head
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 22 }
            spacing: 4
            Row {
                spacing: 12
                Rectangle {
                    width: 38; height: 38; radius: Theme.r(12)
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                    Text { anchors.centerIn: parent; text: picker.glyph; color: Theme.accent
                           font.family: Theme.iconFont; font.pixelSize: 17 }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: "cyberdeck://" + (picker.title || "choose").toLowerCase().replace(/ /g, "-")
                           color: Theme.accent; opacity: 0.85
                           font.family: Theme.iconFont; font.pixelSize: 10 }
                    Text { text: picker.title || "Choose"; color: Theme.fg
                           font.family: Theme.font; font.pixelSize: 18; font.weight: Font.Bold }
                }
            }
            Text { visible: picker.message !== ""; width: parent.width; wrapMode: Text.Wrap
                   text: picker.message; color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 12 }
            Item { width: 1; height: 6 }
            Rectangle {
                width: parent.width; height: 42; radius: Theme.r(21)
                color: Theme.hover
                border.color: search.activeFocus ? Theme.accent : "transparent"
                Row {
                    anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16
                    spacing: 10
                    Text { anchors.verticalCenter: parent.verticalCenter; text: ""; color: Theme.fgDim
                           font.family: Theme.iconFont; font.pixelSize: 13 }
                    TextInput {
                        id: search
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 30
                        color: Theme.fg
                        selectionColor: Theme.accent; selectedTextColor: Theme.accentFg
                        font.family: Theme.font; font.pixelSize: 14
                        clip: true
                        onTextChanged: picker.query = text
                        Text { visible: search.text === ""; text: "Type to search"; color: Theme.fgDim
                               font: search.font }
                        Keys.onPressed: event => {
                            const cols = picker.icons ? 3 : 1;
                            if (event.key === Qt.Key_Escape) { picker.reply("CANCEL"); event.accepted = true; }
                            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                picker.choose(picker.current); event.accepted = true;
                            } else if (event.key === Qt.Key_Down) {
                                picker.current = Math.min(picker.shown.length - 1, picker.current + cols); event.accepted = true;
                            } else if (event.key === Qt.Key_Up) {
                                picker.current = Math.max(0, picker.current - cols); event.accepted = true;
                            } else if (picker.icons && event.key === Qt.Key_Right) {
                                picker.current = Math.min(picker.shown.length - 1, picker.current + 1); event.accepted = true;
                            } else if (picker.icons && event.key === Qt.Key_Left) {
                                picker.current = Math.max(0, picker.current - 1); event.accepted = true;
                            }
                        }
                    }
                }
            }
        }

        GridView {
            id: list
            anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom
                      leftMargin: 14; rightMargin: 14; topMargin: 10; bottomMargin: 14 }
            clip: true
            model: picker.shown
            cellWidth: picker.icons ? width / 3 : width
            cellHeight: picker.icons ? 170 : 44
            currentIndex: picker.current
            highlightFollowsCurrentItem: false
            boundsBehavior: Flickable.StopAtBounds
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)

            delegate: Item {
                id: cell
                required property var modelData
                required property int index
                width: list.cellWidth; height: list.cellHeight
                readonly property bool on: index === picker.current
                Rectangle {
                    anchors.fill: parent; anchors.margins: 3
                    radius: Theme.r(picker.icons ? 16 : 12)
                    color: cell.on ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                                   : (hover.containsMouse ? Theme.hover : "transparent")
                    border.width: cell.on ? 1 : 0
                    border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55)
                    Behavior on color { ColorAnimation { duration: Motion.ms(120) } }
                }
                Rectangle {                          // accent bar on the chosen row
                    visible: !picker.icons
                    x: 3; width: 3; radius: 2
                    anchors.verticalCenter: parent.verticalCenter
                    height: cell.on ? 22 : 0
                    color: Theme.accent
                    Behavior on height { Anim { base: 160 } }
                }
                Image {
                    visible: picker.icons && cell.modelData.icon !== ""
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 10; width: parent.width - 28; height: 120
                    source: cell.modelData.icon.startsWith("/") ? "file://" + cell.modelData.icon : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 320
                }
                Text {
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.leftMargin: picker.icons ? 10 : 16; anchors.rightMargin: 10
                    anchors.verticalCenter: picker.icons ? undefined : parent.verticalCenter
                    anchors.bottom: picker.icons ? parent.bottom : undefined
                    anchors.bottomMargin: 12
                    horizontalAlignment: picker.icons ? Text.AlignHCenter : Text.AlignLeft
                    elide: Text.ElideRight
                    textFormat: picker.markup ? Text.StyledText : Text.PlainText
                    text: picker.markup ? picker.styled(cell.modelData.text) : cell.modelData.plain
                    color: Theme.fg
                    font.family: Theme.font; font.pixelSize: 13
                }
                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: picker.current = cell.index
                    onClicked: picker.choose(cell.index)
                }
            }
        }
        Text {
            visible: picker.shown.length === 0
            anchors.centerIn: list
            text: "Nothing matches"; color: Theme.fgDim
            font.family: Theme.font; font.pixelSize: 13
        }
    }
}
