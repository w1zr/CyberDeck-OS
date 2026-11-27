// CyberDeck OS desktop motion (Settings > Motion). Curves follow Material 3's motion tokens:
// things arriving decelerate into place (emphasized decelerate), things leaving speed up
// (emphasized accelerate). "Bouncy" overshoots a little; "Calm" is slower and softer.
// Durations scale with Settings > Motion > Animation length; Off makes them 0.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property string preset: Config.motionPreset          // snappy | smooth | bouncy | calm | off
    readonly property bool on: Config.motionShell && preset !== "off" && Config.animations
    readonly property real length: Config.motionLength * (preset === "snappy" ? 0.7 : preset === "calm" ? 1.5 : 1.0)

    function ms(base) { return on ? Math.round(base * length) : 0; }

    // [x1, y1, x2, y2, 1, 1] for Easing.BezierSpline
    readonly property var enter: preset === "bouncy" ? [0.34, 1.45, 0.64, 1, 1, 1]
                               : preset === "calm" ? [0.4, 0, 0.2, 1, 1, 1]
                               : [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property var exit: [0.3, 0, 0.8, 0.15, 1, 1]
    readonly property var standard: [0.2, 0, 0, 1, 1, 1]
}
