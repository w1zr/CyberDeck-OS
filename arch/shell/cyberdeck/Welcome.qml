// The sign-in animation: right after you log in (each new session, not when the shell restarts)
// the screen opens from dark, the CyberDeck mark draws itself trace by trace, a greeting rises in,
// then everything fades to reveal the desktop while the bar, dock and widgets slide into place.
// Follows Settings > Motion (Off skips it).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: w
    visible: false
    WlrLayershell.namespace: "cyberdeck-welcome"
    WlrLayershell.layer: WlrLayer.Overlay
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: -1
    color: "transparent"

    readonly property string marker: Quickshell.env("XDG_RUNTIME_DIR") + "/cyberdeck-welcomed"
    property string fullName: ""
    property real draw: 0          // 0..1: how much of the mark is drawn

    // once per login session: $XDG_RUNTIME_DIR is emptied when you log out
    Process {
        id: check
        running: true
        command: ["sh", "-c", "test -e \"$1\" && echo seen; touch \"$1\"; getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1", "sh", w.marker]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                if (lines[0] === "seen") return;
                w.fullName = lines[lines.length - 1] || "";
                if (!Motion.on) return;
                Popups.welcomeDone = false;            // the bar, dock and widgets wait, then slide in
                w.visible = true;
                intro.start();
            }
        }
    }

    Rectangle {
        id: shade
        anchors.fill: parent
        color: Theme.bg
    }

    Item {
        id: mark
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -30
        width: 160; height: 160
        // the Signal mark (same shape as branding/logo-mark.svg); Canvas draws on every renderer
        Canvas {
            id: canvas
            anchors.fill: parent
            onPaint: {
                const c = getContext("2d");
                c.reset();
                c.scale(width / 256, height / 256);
                c.strokeStyle = Theme.accent;
                c.lineWidth = 18;
                c.lineCap = "round";
                c.lineJoin = "round";
                for (const pts of [[[204, 44], [100, 44], [56, 88], [56, 168], [100, 212], [204, 212]],
                                   [[176, 96], [126, 96], [106, 116], [106, 140], [126, 160], [176, 160]]]) {
                    c.beginPath();
                    c.moveTo(pts[0][0], pts[0][1]);
                    for (let k = 1; k < pts.length; k++) c.lineTo(pts[k][0], pts[k][1]);
                    c.stroke();
                }
            }
            Connections { target: Theme; function onAccentChanged() { canvas.requestPaint(); } }
        }
        // the "drawing": a cover that slides off to the right, uncovering the traces
        Rectangle {
            anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.right: parent.right
            anchors.topMargin: -8; anchors.bottomMargin: -8; anchors.rightMargin: -12
            width: (parent.width + 24) * (1 - w.draw)
            color: Theme.bg
        }
        scale: 0.9 + 0.1 * w.draw
    }

    Column {
        id: hello
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: mark.bottom
        anchors.topMargin: 28
        spacing: 6
        opacity: 0
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property int h: new Date().getHours()
            text: (h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening")
                  + (w.fullName ? ", " + w.fullName.split(" ")[0] : "")
            color: Theme.fg
            font.family: Theme.font; font.pixelSize: 30; font.weight: Font.Bold
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "CyberDeck"
            color: Theme.fgDim
            font.family: Theme.font; font.pixelSize: 14; font.letterSpacing: 4
            font.capitalization: Font.AllUppercase
        }
        transform: Translate { id: helloRise; y: 16 }
    }

    SequentialAnimation {
        id: intro
        PauseAnimation { duration: 150 }
        NumberAnimation { target: w; property: "draw"; from: 0; to: 1; duration: Motion.ms(720)
                          easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.enter }
        ParallelAnimation {
            NumberAnimation { target: hello; property: "opacity"; to: 1; duration: Motion.ms(380) }
            NumberAnimation { target: helloRise; property: "y"; to: 0; duration: Motion.ms(480)
                              easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.enter }
        }
        PauseAnimation { duration: 650 }
        ParallelAnimation {                          // reveal the desktop
            NumberAnimation { target: shade; property: "opacity"; to: 0; duration: Motion.ms(560)
                              easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard }
            NumberAnimation { target: mark; property: "opacity"; to: 0; duration: Motion.ms(360) }
            NumberAnimation { target: hello; property: "opacity"; to: 0; duration: Motion.ms(360) }
            NumberAnimation { target: mark; property: "scale"; to: 1.25; duration: Motion.ms(560)
                              easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.exit }
        }
        ScriptAction { script: { w.visible = false; Popups.welcomeDone = true; } }
    }
}
