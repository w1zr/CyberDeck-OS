// Opens a popup out of the button that opened it and closes it back into that button (like
// macOS and the nicer Linux shells): it grows from that point while it slides into place and
// fades in, and on closing it shrinks back towards it. Put it inside the popup's card; it moves
// its parent with a Scale and a Translate, so the card's own anchors stay untouched.
//   open      true: grow out; false: shrink back (keep the window visible while `closing`)
//   screenX/Y the card's top-left corner on the screen, to place the clicked button
//   fallbackX/Y where it grows from when no button was clicked (shortcut, command): card pixels
// Timing and curves come from Settings > Motion (Motion.qml); with motion off it just appears.
import QtQuick

Item {
    id: e
    property bool open: false
    property real screenX: 0
    property real screenY: 0
    property real fallbackX: target ? target.width / 2 : 0
    property real fallbackY: 0
    property real start: 0.18            // how small it starts (fraction of its size)
    property int base: 440
    readonly property bool closing: shrink.running
    readonly property Item target: parent
    visible: false

    // the point it grows from, in the card's own pixels (it can lie outside the card: the bar
    // button is above a panel, the dock button below the menu)
    property real ox: fallbackX
    property real oy: fallbackY
    function pickOrigin() {
        const o = Popups.recentOrigin();
        if (o) { ox = o.x - screenX; oy = o.y - screenY; }
        else { ox = fallbackX; oy = fallbackY; }
    }

    Scale { id: sc; origin.x: e.ox; origin.y: e.oy; xScale: 1; yScale: 1 }
    Binding { target: e.target; property: "transform"; value: sc; when: e.target !== null }

    onOpenChanged: {
        if (!target) return;
        if (open) {
            pickOrigin();
            shrink.stop();
            if (Motion.ms(base) === 0) { target.opacity = 1; sc.xScale = 1; sc.yScale = 1; return; }
            target.opacity = 0; sc.xScale = start; sc.yScale = start * 0.6;
            grow.restart();
        } else {
            grow.stop();
            if (Motion.ms(base) === 0) { target.opacity = 0; return; }
            shrink.restart();
        }
    }
    Component.onCompleted: if (open && target) { target.opacity = 1; }

    ParallelAnimation {
        id: grow
        NumberAnimation { target: e.target; property: "opacity"; to: 1
                          duration: Motion.ms(e.base * 0.45); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard }
        NumberAnimation { target: sc; property: "xScale"; to: 1
                          duration: Motion.ms(e.base); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.enter }
        NumberAnimation { target: sc; property: "yScale"; to: 1
                          duration: Motion.ms(e.base * 1.08); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.enter }
    }
    ParallelAnimation {
        id: shrink
        NumberAnimation { target: e.target; property: "opacity"; to: 0
                          duration: Motion.ms(e.base * 0.5); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.exit }
        NumberAnimation { target: sc; property: "xScale"; to: e.start
                          duration: Motion.ms(e.base * 0.55); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.exit }
        NumberAnimation { target: sc; property: "yScale"; to: e.start * 0.6
                          duration: Motion.ms(e.base * 0.55); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.exit }
    }
}
