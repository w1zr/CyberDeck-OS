// Eases its parent in from the side, `order` steps after the others: list rows in the side
// panels, when they appear and each time the panel opens (call play()).
import QtQuick

Item {
    id: st
    property int order: 0
    property real shift: 22
    readonly property Item target: parent
    visible: false

    Translate { id: tr; x: 0 }
    Binding { target: st.target; property: "transform"; value: tr; when: st.target !== null }

    function play() {
        if (!target) return;
        if (Motion.ms(340) === 0) { target.opacity = 1; tr.x = 0; return; }
        anim.restart();
    }
    Component.onCompleted: play()

    SequentialAnimation {
        id: anim
        ScriptAction { script: { st.target.opacity = 0; tr.x = st.shift; } }
        PauseAnimation { duration: Motion.ms(80 + Math.min(st.order, 10) * 40) }
        ParallelAnimation {
            NumberAnimation { target: st.target; property: "opacity"; to: 1; duration: Motion.ms(300)
                              easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard }
            NumberAnimation { target: tr; property: "x"; to: 0; duration: Motion.ms(340)
                              easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.enter }
        }
    }
}
