// The infinite desktop (Settings > Windows > Infinite desktop): on the "canvas" workspace
// (Super+C) windows float on an endless desktop. This layer sits under the windows and pans
// the whole desktop when you drag or scroll an empty spot; a minimap in the corner shows where
// your windows are (click it to go there). Hyprland does the moving (cd_pan in cyberdeck.lua);
// keys: Super+Ctrl+arrows pan, Super+Ctrl+Home goes back to the start.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io

PanelWindow {
    id: canvas
    required property var modelData
    screen: modelData

    // (the focused workspace: a monitor's activeWorkspace isn't updated for a named workspace
    // that Hyprland creates on the fly)
    readonly property var ws: Hyprland.focusedWorkspace
    readonly property bool active: Config.infiniteDesktop && ws !== null && ws.name === "canvas"
    visible: active
    WlrLayershell.namespace: "cyberdeck-canvas"
    WlrLayershell.layer: WlrLayer.Bottom              // under every window: only empty spots reach it
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    // ---------- panning: drag / scroll moves the view; sent to Hyprland about 40 times a second
    property real pendX: 0
    property real pendY: 0
    function pan(dx, dy) { pendX += dx; pendY += dy; if (!flush.running) flush.start(); }
    Timer {
        id: flush
        interval: 25
        onTriggered: {
            const dx = Math.round(canvas.pendX), dy = Math.round(canvas.pendY);
            canvas.pendX -= dx; canvas.pendY -= dy;
            if (dx !== 0 || dy !== 0) {
                Hyprland.dispatch("function() cd_pan(" + dx + ", " + dy + ") end");
                refresh.restart();
            }
        }
    }
    Timer { id: refresh; interval: 120; onTriggered: clients.running = true }
    onActiveChanged: if (active) { clients.running = true; hint.opacity = 1; hintTimer.restart(); }
    Timer { interval: 1500; repeat: true; running: canvas.active; onTriggered: clients.running = true }

    // where the windows are (for the minimap): Hyprland's own list, read after each pan
    property var wins: []
    Process {
        id: clients
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const out = [];
                    for (const c of JSON.parse(text))
                        if (c.workspace && c.workspace.name === "canvas" && c.mapped !== false)
                            out.push({ x: c.at[0], y: c.at[1], w: c.size[0], h: c.size[1], focus: c.focusHistoryID === 0 });
                    canvas.wins = out;
                } catch (e) {}
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property real lx: 0
        property real ly: 0
        onPressed: mouse => { lx = mouse.x; ly = mouse.y; }
        onPositionChanged: mouse => {
            if (!pressed) return;
            canvas.pan(mouse.x - lx, mouse.y - ly);   // windows follow the pointer, like grabbing the desk
            lx = mouse.x; ly = mouse.y;
        }
        onWheel: wheel => {
            const step = 90;
            const dx = wheel.angleDelta.x !== 0 ? wheel.angleDelta.x / 120 * step
                       : (wheel.modifiers & Qt.ShiftModifier ? wheel.angleDelta.y / 120 * step : 0);
            const dy = (wheel.modifiers & Qt.ShiftModifier) ? 0 : wheel.angleDelta.y / 120 * step;
            canvas.pan(dx, dy);
        }
    }

    // ---------- minimap: every window on the canvas and the part of it you're looking at
    // the area to show: all windows plus the screen
    readonly property var world: {
        let x0 = 0, y0 = 0, x1 = canvas.width, y1 = canvas.height;
        for (const w of wins) {
            x0 = Math.min(x0, w.x); y0 = Math.min(y0, w.y);
            x1 = Math.max(x1, w.x + w.w); y1 = Math.max(y1, w.y + w.h);
        }
        const pad = 200;
        return { x: x0 - pad, y: y0 - pad, w: x1 - x0 + 2 * pad, h: y1 - y0 + 2 * pad };
    }

    Rectangle {
        id: map
        anchors.right: parent.right; anchors.bottom: parent.bottom
        anchors.rightMargin: 20; anchors.bottomMargin: 90
        width: 220; height: 140
        radius: Theme.r(14)
        color: Theme.panel
        border.width: 1; border.color: Theme.edge
        clip: true
        Reveal { active: canvas.active; rise: 16; base: 420 }
        readonly property real s: Math.min((width - 16) / canvas.world.w, (height - 16) / canvas.world.h)
        readonly property real ox: (width - canvas.world.w * s) / 2
        readonly property real oy: (height - canvas.world.h * s) / 2

        Rectangle {                                  // what's on screen now
            x: map.ox + (0 - canvas.world.x) * map.s
            y: map.oy + (0 - canvas.world.y) * map.s
            width: canvas.width * map.s; height: canvas.height * map.s
            radius: 3
            color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.10)
            border.width: 1; border.color: Theme.accent
        }
        Repeater {
            model: canvas.wins
            Rectangle {
                required property var modelData
                x: map.ox + (modelData.x - canvas.world.x) * map.s
                y: map.oy + (modelData.y - canvas.world.y) * map.s
                width: Math.max(3, modelData.w * map.s); height: Math.max(3, modelData.h * map.s)
                radius: 2
                color: modelData.focus ? Theme.accent : Theme.fgDim
                opacity: modelData.focus ? 0.9 : 0.55
                Behavior on x { Anim { base: 160 } }
                Behavior on y { Anim { base: 160 } }
            }
        }
        MouseArea {                                  // click: bring that spot to the middle
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                const wx = canvas.world.x + (mouse.x - map.ox) / map.s;
                const wy = canvas.world.y + (mouse.y - map.oy) / map.s;
                canvas.pan(canvas.width / 2 - wx, canvas.height / 2 - wy);
            }
        }
        Text {
            anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 8
            text: "󰆾  INFINITE"
            color: Theme.accent
            font.family: Theme.iconFont; font.pixelSize: 10; font.weight: Font.Bold
        }
    }

    // ---------- a hint when you arrive
    Rectangle {
        id: hint
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 96
        width: hintText.implicitWidth + 32; height: 36
        radius: Theme.r(18)
        color: Theme.panel
        border.width: 1; border.color: Theme.edge
        opacity: 0
        visible: opacity > 0
        Behavior on opacity { Anim { base: 400 } }
        Text {
            id: hintText
            anchors.centerIn: parent
            text: "Drag or scroll the desktop to move around  ·  Super+Ctrl+Home: back to the start"
            color: Theme.fg
            font.family: Theme.font; font.pixelSize: 12
        }
    }
    Timer { id: hintTimer; interval: 4500; onTriggered: hint.opacity = 0 }
}
