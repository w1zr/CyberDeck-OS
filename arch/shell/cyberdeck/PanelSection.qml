// A section title in a side panel, like the CyberDeck Menu's; while `busy` a light sweeps along
// the line after it (a scan in progress).
import QtQuick

Item {
    id: sec
    property string text: ""
    property bool busy: false
    width: parent ? parent.width : 0
    height: 16
    Text {
        id: label
        anchors.verticalCenter: parent.verticalCenter
        text: sec.text
        color: Theme.fgDim
        font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold; font.capitalization: Font.AllUppercase
        font.letterSpacing: 0.6
    }
    Rectangle {
        anchors { left: label.right; leftMargin: 12; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 2; radius: 1
        color: Theme.line
        clip: true
        opacity: sec.busy ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.ms(240) } }
        Rectangle {
            id: sweep
            width: parent.width * 0.35; height: parent.height; radius: 1
            color: Theme.accent
            x: -width
            NumberAnimation {
                id: sweepAnim
                target: sweep; property: "x"
                from: -sweep.width; to: sweep.parent.width
                duration: 1200; easing.type: Easing.InOutQuad; loops: Animation.Infinite
            }
            readonly property bool go: sec.busy && sec.visible && Motion.on
            onGoChanged: if (go) sweepAnim.restart(); else sweepAnim.stop()
            Component.onCompleted: if (go) sweepAnim.restart()
        }
    }
}
