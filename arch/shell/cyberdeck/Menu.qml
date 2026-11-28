// CyberDeck Menu: Super+Space, or the logo in the bar and dock.
// Type to search apps, settings and more: a sum like 12*7 is worked out (Enter copies it), and
// you can search the web or run a command. Categories on the left; Pinned are the dock's apps,
// Recent the ones you open most. Arrows move, Enter opens, right-click pins/unpins to the dock.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: menu
    visible: Popups.menuOpen || emerge.closing
    WlrLayershell.namespace: "cyberdeck-shell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: -1
    color: "transparent"

    property string query: ""
    property string category: "all"
    property var launches: ({})            // app id -> { n: times opened, t: last time }
    property string fullName: ""
    property string version: ""             // VERSION_ID from /etc/os-release
    readonly property string home: Quickshell.env("HOME")

    function close() { Popups.menuOpen = false; }

    // ---------------------------------------------------------------- apps
    readonly property var categories: [
        { id: "pinned", label: "Pinned", icon: "" },
        { id: "recent", label: "Recent", icon: "" },
        { id: "all", label: "All apps", icon: "" },
        { id: "Network", label: "Internet", icon: "" },
        { id: "Office", label: "Office", icon: "" },
        { id: "Graphics", label: "Graphics", icon: "" },
        { id: "AudioVideo", label: "Media", icon: "" },
        { id: "Development", label: "Development", icon: "" },
        { id: "Game", label: "Games", icon: "" },
        { id: "System", label: "System", icon: "" }
    ]
    // not shown: the Xfce "Lite" session's own settings panels, and helper entries
    // (one "Terminal" opens the terminal picked in Settings, so the per-terminal entries are hidden)
    readonly property var hidden: ["footclient", "foot-server", "foot", "kitty", "Alacritty", "xfce4-terminal",
                                   "xfce4-about", "xfce4-web-browser", "xfce4-mail-reader", "xfce4-file-manager",
                                   "thunar", "thunar-bulk-rename", "thunar-settings",   // the Lite desktop needs Thunar; Files is ours
                                   "xfce4-settings-manager", "nwg-look", "rofi", "rofi-theme-selector", "calamares",
                                   "stoken-gui", "stoken-gui-small", "xgps", "xgpsspeed", "avahi-discover",
                                   "bssh", "bvnc", "qv4l2", "qvidcap", "cmake-gui", "lstopo", "vim"]
    function shown(e) {
        if (e.noDisplay || hidden.includes(e.id)) return false;
        const c = e.categories || [];
        return !c.some(x => x.startsWith("X-XFCE"));
    }
    readonly property var allApps: {
        const list = [];
        for (const e of DesktopEntries.applications.values) if (shown(e)) list.push(e);
        list.sort((a, b) => a.name.localeCompare(b.name));
        return list;
    }
    function score(e, q) {
        const n = e.name.toLowerCase();
        if (n.startsWith(q)) return 3;
        if (n.includes(q)) return 2;
        const extra = ((e.genericName || "") + " " + (e.comment || "") + " " + (e.keywords || []).join(" ")).toLowerCase();
        return extra.includes(q) ? 1 : 0;
    }
    readonly property var apps: {
        const q = query.trim().toLowerCase();
        if (q !== "") {
            return allApps.map(e => ({ e: e, s: score(e, q) })).filter(x => x.s > 0)
                          .sort((a, b) => b.s - a.s || (launches[b.e.id] ? launches[b.e.id].n : 0) - (launches[a.e.id] ? launches[a.e.id].n : 0))
                          .map(x => x.e);
        }
        if (category === "pinned") {
            const out = [];
            for (const id of Config.pinned) {
                const e = DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id);
                if (e) out.push(e);
            }
            return out;
        }
        if (category === "recent")
            return allApps.filter(e => launches[e.id]).sort((a, b) => launches[b.id].t - launches[a.id].t).slice(0, 18);
        if (category === "all") return allApps;
        if (category === "System")
            return allApps.filter(e => (e.categories || []).some(c => ["System", "Settings", "Utility"].includes(c)));
        return allApps.filter(e => (e.categories || []).includes(category));
    }
    function isPinned(e) { return Config.pinned.includes(e.id); }
    function launch(e) {
        if (!e) return;
        const l = Object.assign({}, launches);
        const cur = l[e.id] || { n: 0, t: 0 };
        l[e.id] = { n: cur.n + 1, t: Date.now() };
        launches = l;
        launchFile.setText(JSON.stringify(l));
        e.execute();
        close();
    }
    function togglePin(e) {
        Sys.run((isPinned(e) ? "cyberdeck-apply --unpin " : "cyberdeck-apply --pin ") + e.id);
    }

    // ---------------------------------------------------------------- extras in search
    readonly property string sum: {
        const q = query.replace(/\s/g, "");
        if (!/^[0-9.+\-*/()%^]+$/.test(q) || !/[+\-*/%^]/.test(q) || !/\d$|\)$/.test(q)) return "";
        try {
            const v = Function("return (" + q.replace(/\^/g, "**") + ")")();   // digits and operators only
            return (typeof v === "number" && isFinite(v)) ? String(Math.round(v * 1e10) / 1e10) : "";
        } catch (e) { return ""; }
    }
    readonly property var settingsPages: [
        { page: "home", name: "Settings: Home", words: "settings home quick switches light mode" },
        { page: "look", name: "Settings: Look", words: "theme colour color glass transparency blur layout widgets clock rounding gaps" },
        { page: "motion", name: "Settings: Motion", words: "motion animation animations speed bouncy smooth snappy calm" },
        { page: "bar", name: "Settings: Bar and dock", words: "bar dock taskbar panel island workspaces tinted icons position" },
        { page: "wallpaper", name: "Settings: Wallpaper", words: "wallpaper background live video picture" },
        { page: "apps", name: "Settings: Apps", words: "apps terminal shell kitty foot alacritty bash zsh fish install office gaming steam" },
        { page: "system", name: "Settings: System", words: "system name hostname password lock scale display" }
    ]
    readonly property var extras: {
        const q = query.trim().toLowerCase();
        if (q === "") return [];
        const out = [];
        if (sum !== "") out.push({ kind: "sum", label: "= " + sum, sub: "Enter copies the answer", icon: "" });
        for (const p of settingsPages)
            if (q.length >= 3 && (p.words.includes(q) || p.name.toLowerCase().includes(q)))
                out.push({ kind: "settings", page: p.page, label: p.name, sub: "Open in CyberDeck Settings", icon: "" });
        out.push({ kind: "web", label: "Search the web for “" + query.trim() + "”", sub: "DuckDuckGo in your browser", icon: "" });
        out.push({ kind: "run", label: "Run “" + query.trim() + "”", sub: "In a terminal", icon: "" });
        return out;
    }
    function doExtra(x) {
        if (x.kind === "sum") Quickshell.execDetached(["wl-copy", sum]);
        else if (x.kind === "settings") Quickshell.execDetached(["cyberdeck-settings", x.page]);
        else if (x.kind === "web") Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(query.trim())]);
        else if (x.kind === "run")
            Quickshell.execDetached(["cyberdeck-terminal", "sh", "-c", query.trim() + "; exec \"${SHELL:-bash}\""]);
        close();
    }
    function accept() {
        if (apps.length > 0) launch(apps[Math.max(0, grid.currentIndex)]);
        else if (extras.length > 0) doExtra(extras[0]);
    }

    // ---------------------------------------------------------------- state files
    FileView {
        path: "/etc/os-release"
        printErrors: false
        onLoaded: {
            const m = text().match(/^VERSION_ID="?([^"\r\n]*)"?/m);
            menu.version = m ? m[1] : "";
        }
    }
    FileView {
        id: launchFile
        path: menu.home + "/.local/state/cyberdeck/launches.json"
        printErrors: false
        onLoaded: { try { menu.launches = JSON.parse(text()); } catch (e) { menu.launches = {}; } }
    }
    Process {
        running: true
        command: ["sh", "-c", "mkdir -p \"$HOME/.local/state/cyberdeck\"; getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1"]
        stdout: StdioCollector { onStreamFinished: menu.fullName = text.trim() }
    }
    Connections { target: Popups; function onMenuOpenChanged() { if (Popups.menuOpen) menu.opened(); } }
    function opened() {
        query = ""; search.text = "";
        category = Object.keys(launches).length > 0 ? "recent" : "all";
        grid.currentIndex = 0;
        search.forceActiveFocus();
    }

    // ---------------------------------------------------------------- look
    Rectangle {
        anchors.fill: parent
        color: Config.blurOn ? Qt.rgba(0, 0, 0, 0.35) : Qt.rgba(0, 0, 0, 0.55)
        opacity: panel.opacity                     // the dimming comes and goes with the menu
        MouseArea { anchors.fill: parent; onClicked: menu.close() }
    }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 940)
        height: Math.min(parent.height - 120, 640)
        radius: Theme.r(26)
        color: Theme.panel
        border.color: Theme.edge
        GlassSheen { strength: 0.8 }
        MouseArea { anchors.fill: parent }          // clicks inside don't close it
        Emerge {                                    // grows out of the menu button (Emerge.qml)
            id: emerge
            open: Popups.menuOpen
            screenX: panel.x; screenY: panel.y           // this window covers the whole screen
            fallbackY: panel.height / 2                  // shortcut: grows from its middle
            start: 0.12
            base: 480
        }

        // ---- header: you + search
        Item {
            id: header
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 22 }
            height: 52
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12
                Rectangle {
                    width: 44; height: 44; radius: Theme.r(22); color: Theme.accent; clip: true
                    Glyph { anchors.fill: parent; visible: face.status !== Image.Ready
                            text: (menu.fullName || Quickshell.env("USER")).charAt(0).toUpperCase()
                            color: Theme.accentFg; family: Theme.font; size: 19; bold: true }
                    Image { id: face; anchors.fill: parent; source: "file://" + menu.home + "/.face"
                            fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        readonly property int h: Sys.now.getHours()
                        text: (h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening")
                              + ", " + (menu.fullName ? menu.fullName.split(" ")[0] : Quickshell.env("USER"))
                        color: Theme.fg; font.family: Theme.font; font.pixelSize: 17; font.weight: Font.Bold
                    }
                    Text { text: Sys.date + "  ·  " + Sys.time; color: Theme.fgDim
                           font.family: Theme.font; font.pixelSize: 12 }
                }
            }
            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(420, parent.width - 340); height: 44; radius: Theme.r(22)
                color: Theme.hover
                border.color: search.activeFocus ? Theme.accent : "transparent"
                Behavior on border.color { ColorAnimation { duration: Motion.ms(160) } }
                Row {
                    anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16
                    spacing: 10
                    Text { anchors.verticalCenter: parent.verticalCenter; text: ""; color: Theme.fgDim
                           font.family: Theme.iconFont; font.pixelSize: 14 }
                    TextInput {
                        id: search
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 30
                        color: Theme.fg
                        selectionColor: Theme.accent; selectedTextColor: Theme.accentFg
                        font.family: Theme.font; font.pixelSize: 15
                        clip: true
                        onTextChanged: { menu.query = text; grid.currentIndex = 0; }
                        Keys.onEscapePressed: text !== "" ? text = "" : menu.close()
                        Keys.onReturnPressed: menu.accept()
                        Keys.onEnterPressed: menu.accept()
                        Keys.onDownPressed: grid.moveCurrentIndexDown()
                        Keys.onUpPressed: grid.moveCurrentIndexUp()
                        Keys.onTabPressed: {
                            const i = menu.categories.findIndex(c => c.id === menu.category);
                            menu.category = menu.categories[(i + 1) % menu.categories.length].id;
                            grid.currentIndex = 0;
                        }
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Right && cursorPosition === text.length) { grid.moveCurrentIndexRight(); event.accepted = true; }
                            else if (event.key === Qt.Key_Left && cursorPosition === 0) { grid.moveCurrentIndexLeft(); event.accepted = true; }
                        }
                        Text { visible: search.text === ""
                               anchors.verticalCenter: parent.verticalCenter
                               text: "Search apps, settings, sums, the web…"; color: Theme.fgDim
                               font.family: Theme.font; font.pixelSize: 15 }
                    }
                }
            }
        }

        // ---- left: categories, then quick actions and power
        Column {
            id: side
            anchors { left: parent.left; top: header.bottom; bottom: parent.bottom; margins: 22; topMargin: 14 }
            width: 196
            spacing: 0
            Column {                                      // CyberDeck, its mark and version
                width: side.width
                bottomPadding: 12
                spacing: 2
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    source: Theme.logo
                    sourceSize: Qt.size(48, 48)
                    width: 48; height: 48
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "CyberDeck"
                    color: Theme.fg
                    font.family: Theme.font; font.pixelSize: 17; font.weight: Font.Bold
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: menu.version !== "" ? "v" + menu.version : ""
                    color: Theme.fgDim
                    font.family: Theme.font; font.pixelSize: 11
                }
            }
            Repeater {
                model: menu.categories
                Rectangle {
                    required property var modelData
                    readonly property bool on: menu.query === "" && menu.category === modelData.id
                    width: side.width; height: 33; radius: Theme.r(11)
                    color: on ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                              : ca.containsMouse ? Theme.hover : "transparent"
                    Behavior on color { ColorAnimation { duration: Motion.ms(140) } }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left; anchors.leftMargin: 12
                        spacing: 12
                        Text { width: 18; horizontalAlignment: Text.AlignHCenter; text: modelData.icon
                               color: parent.parent.on ? Theme.accent : Theme.fgDim
                               font.family: Theme.iconFont; font.pixelSize: 14 }
                        Text { text: modelData.label; color: parent.parent.on ? Theme.accent : Theme.fg
                               font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold }
                    }
                    MouseArea { id: ca; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { search.text = ""; menu.category = modelData.id; grid.currentIndex = 0; search.forceActiveFocus(); } }
                }
            }
        }
        Column {
            anchors { left: parent.left; bottom: parent.bottom; margins: 22 }
            width: 196
            spacing: 10
            Grid {                                        // quick actions
                columns: 4; spacing: 8
                Repeater {
                    model: [
                        { g: "", tip: "Settings", cmd: ["cyberdeck-settings"] },
                        { g: "", tip: "Files", cmd: ["cyberdeck-files"] },
                        { g: "", tip: "Terminal", cmd: ["cyberdeck-terminal"] },
                        { g: "", tip: "Wallpaper", cmd: ["cyberdeck-wallpaper", "--pick"] }
                    ]
                    MenuButton { required property var modelData; glyph: modelData.g; tip: modelData.tip
                                 onClicked: { Quickshell.execDetached(modelData.cmd); menu.close(); } }
                }
            }
            Grid {                                        // power
                columns: 4; spacing: 8
                Repeater {
                    model: [
                        { g: "", tip: "Lock", cmd: ["loginctl", "lock-session"] },
                        { g: "", tip: "Log out", cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"] },
                        { g: "", tip: "Restart", cmd: ["systemctl", "reboot"] },
                        { g: "", tip: "Shut down", cmd: ["systemctl", "poweroff"] }
                    ]
                    MenuButton { required property var modelData; glyph: modelData.g; tip: modelData.tip
                                 danger: modelData.tip === "Shut down"
                                 onClicked: { menu.close(); Quickshell.execDetached(modelData.cmd); } }
                }
            }
        }

        // ---- right: search extras and the app grid
        Item {
            id: main
            anchors { left: side.right; right: parent.right; top: header.bottom; bottom: footer.top
                      leftMargin: 18; rightMargin: 22; topMargin: 18 }

            Text {
                id: sectionTitle
                text: menu.query !== "" ? (menu.apps.length + (menu.apps.length === 1 ? " app" : " apps"))
                                        : menu.categories.find(c => c.id === menu.category).label
                color: Theme.fgDim
                font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold; font.capitalization: Font.AllUppercase
            }
            Column {
                id: extrasCol
                anchors.top: sectionTitle.bottom; anchors.topMargin: 8
                width: parent.width
                spacing: 4
                Repeater {
                    model: menu.query !== "" && menu.apps.length < 4 ? menu.extras : menu.extras.filter(x => x.kind === "sum")
                    Rectangle {
                        required property var modelData
                        required property int index
                        width: extrasCol.width; height: 44; radius: Theme.r(12)
                        color: ea.containsMouse || (menu.apps.length === 0 && index === 0) ? Theme.hover : "transparent"
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left; anchors.leftMargin: 12
                            spacing: 12
                            Text { anchors.verticalCenter: parent.verticalCenter; width: 20; horizontalAlignment: Text.AlignHCenter
                                   text: modelData.icon; color: Theme.accent; font.family: Theme.iconFont; font.pixelSize: 15 }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                Text { text: modelData.label; color: Theme.fg; font.family: Theme.font; font.pixelSize: 14
                                       font.weight: modelData.kind === "sum" ? Font.Bold : Font.DemiBold }
                                Text { text: modelData.sub; color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 11 }
                            }
                        }
                        MouseArea { id: ea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: menu.doExtra(modelData) }
                    }
                }
            }
            Text {
                visible: menu.apps.length === 0 && menu.query === ""
                anchors.centerIn: parent
                text: menu.category === "recent" ? "Apps you open show up here" : "Nothing here yet"
                color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 14
            }

            GridView {
                id: grid
                anchors { left: parent.left; right: parent.right; top: extrasCol.bottom; bottom: parent.bottom; topMargin: 8 }
                clip: true
                cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 118)))
                cellHeight: 108
                model: menu.apps
                keyNavigationEnabled: true
                highlightFollowsCurrentItem: true
                boundsBehavior: Flickable.StopAtBounds
                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property bool current: GridView.isCurrentItem
                    width: grid.cellWidth; height: grid.cellHeight
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 4
                        radius: Theme.r(16)
                        color: cell.current ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.20)
                                            : am.containsMouse ? Theme.hover : "transparent"
                        border.color: cell.current ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55) : "transparent"
                        Behavior on color { ColorAnimation { duration: Motion.ms(120) } }
                    }
                    IconImage {
                        id: icon
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 14
                        implicitSize: am.containsMouse ? 52 : 48
                        Behavior on implicitSize { Anim { base: 140 } }
                        source: Quickshell.iconPath(cell.modelData.icon || "application-x-executable", "application-x-executable")
                    }
                    Text {
                        visible: menu.isPinned(cell.modelData)
                        anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 12
                        text: ""; color: Theme.accent; font.family: Theme.iconFont; font.pixelSize: 10
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top; anchors.topMargin: 70
                        width: parent.width - 16
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        maximumLineCount: 2; wrapMode: Text.Wrap
                        text: cell.modelData.name
                        color: cell.current ? Theme.fg : Theme.fg
                        font.family: Theme.font; font.pixelSize: 12; font.weight: cell.current ? Font.Bold : Font.Medium
                    }
                    MouseArea {
                        id: am
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onEntered: grid.currentIndex = cell.index
                        onClicked: mouse => mouse.button === Qt.RightButton ? menu.togglePin(cell.modelData) : menu.launch(cell.modelData)
                    }
                }
            }
        }

        Text {
            id: footer
            anchors { right: parent.right; bottom: parent.bottom; margins: 22 }
            leftPadding: 218
            text: "Enter  open      Right-click  pin to dock      Tab  next category      Esc  close"
            color: Theme.fgDim
            font.family: Theme.font; font.pixelSize: 11
        }
    }
}
