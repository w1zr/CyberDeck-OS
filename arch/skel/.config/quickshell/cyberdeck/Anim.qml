// A number animation that follows Settings > Motion.
//   kind: "enter" (arriving), "exit" (leaving) or "standard" (moving/resizing in place)
import QtQuick

NumberAnimation {
    property int base: 300
    property string kind: "standard"
    duration: Motion.ms(base)
    easing.type: Easing.BezierSpline
    easing.bezierCurve: kind === "enter" ? Motion.enter : kind === "exit" ? Motion.exit : Motion.standard
}
