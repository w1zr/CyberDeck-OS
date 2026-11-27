// Plays an entrance on its parent each time `active` turns true: fade in, rise from `rise` px
// and grow from `from` scale, using the Motion settings.
import QtQuick

Item {
    id: r
    property bool active: true
    property real rise: 12
    property real from: 0.96
    property int base: 380
    readonly property Item target: parent
    visible: false                       // takes no space in rows and columns

    function play() {
        if (!target) return;
        if (Motion.ms(base) === 0) { target.opacity = 1; target.scale = 1; shift.value = 0; return; }
        anim.restart();
    }
    onActiveChanged: if (active) play()
    Component.onCompleted: if (active) play()

    // the parent moves through a Translate so its own anchors/positions stay untouched
    Translate { id: shift; property real value: 0; y: value }

    Binding { target: r.target; property: "transform"; value: shift; when: r.target !== null }

    ParallelAnimation {
        id: anim
        NumberAnimation { target: r.target; property: "opacity"; from: 0; to: 1
                          duration: Motion.ms(r.base * 0.7); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard }
        NumberAnimation { target: r.target; property: "scale"; from: r.from; to: 1
                          duration: Motion.ms(r.base); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.enter }
        NumberAnimation { target: shift; property: "value"; from: r.rise; to: 0
                          duration: Motion.ms(r.base); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.enter }
    }
}
