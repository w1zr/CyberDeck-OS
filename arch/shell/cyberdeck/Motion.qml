// CyberDeck OS desktop motion (Settings > Motion). Curves follow Material 3's motion tokens:
// things arriving decelerate into place (emphasized decelerate), things leaving speed up
// (emphasized accelerate). Settings > Motion > Bounce adds overshoot, Feel picks the easing, and
// the length and Desktop speed scale every duration; Off makes them 0.
// (Settings' curve preview draws the same curves: keep cyberdeck-settings MOTION_* in step.)
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property string preset: Config.motionPreset
    readonly property bool on: Config.motionShell && preset !== "off" && Config.animations
    readonly property real length: Config.motionLength * Config.motionSpeedShell
                                   * ({ snappy: 0.7, calm: 1.5, minimal: 0.6, lively: 0.85 }[preset] || 1.0)

    function ms(base) { return on ? Math.round(base * length) : 0; }

    readonly property var curves: ({
        glide: [0.05, 0.7, 0.1, 1, 1, 1],
        inout: [0.65, 0, 0.35, 1, 1, 1],
        expressive: [0.16, 1, 0.3, 1, 1, 1],
        linear: [0, 0, 1, 1, 1, 1],
        calm: [0.4, 0, 0.2, 1, 1, 1],
        standard: [0.2, 0, 0, 1, 1, 1]
    })
    readonly property var bounces: ({
        little: [0.34, 1.22, 0.64, 1, 1, 1],
        springy: [0.34, 1.45, 0.64, 1, 1, 1],
        very: [0.3, 1.9, 0.5, 1, 1, 1]
    })
    // the style's own choices, unless Bounce / Feel say otherwise
    readonly property string bounce: Config.motionBounce !== "style" ? Config.motionBounce
                                     : preset === "bouncy" ? "springy" : preset === "lively" ? "little" : "none"
    readonly property string feel: Config.motionCurve !== "style" ? Config.motionCurve
                                   : preset === "calm" ? "calm" : preset === "minimal" ? "standard" : "glide"

    // [x1, y1, x2, y2, 1, 1] for Easing.BezierSpline
    readonly property var enter: bounces[bounce] || curves[feel]
    readonly property var exit: feel === "inout" ? curves.inout : feel === "linear" ? curves.linear
                                : [0.3, 0, 0.8, 0.15, 1, 1]
    readonly property var standard: feel === "linear" ? curves.linear : feel === "inout" ? curves.inout
                                    : curves.standard
}
