// A card that drops from the bar's right side: the network, Bluetooth and sound panels.
// The CyberDeck Menu's look (Theme.panel, Theme.r() corners, Theme.edge outline); it opens with
// Motion's curves (fades in, grows and drops into place) and closes the other way.
// Esc (escapePressed) or a click outside (closeRequested) closes it. Children go in a column.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: side

    property bool open: false
    property int cardWidth: 400
    default property alias content: body.data
    signal closeRequested()
    signal escapePressed()
    signal returnPressed()
    function focusCard() { card.forceActiveFocus(); }

    readonly property bool bottom: Config.barPosition === "bottom"
    visible: open || closing.running
    WlrLayershell.namespace: "cyberdeck-shell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    anchors { top: !bottom; bottom: bottom; right: true }
    margins { top: Theme.barHeight + Theme.gap * 2; bottom: Theme.barHeight + Theme.gap * 2; right: Theme.gap * 2 }
    exclusiveZone: 0
    implicitWidth: cardWidth + 20
    implicitHeight: Math.min(680, (screen ? screen.height : 900) - Theme.barHeight - Theme.gap * 6)
    color: "transparent"
    // only the card takes the pointer; the rest of this window lets clicks through
    mask: Region { item: card }

    HyprlandFocusGrab {
        windows: [ side ]
        active: side.open
        onCleared: side.closeRequested()
    }

    onOpenChanged: {
        if (open) { closing.stop(); opening.restart(); card.forceActiveFocus(); }
        else if (Motion.ms(220) > 0) closing.restart();
    }

    Rectangle {
        id: card
        anchors { right: parent.right; top: side.bottom ? undefined : parent.top; bottom: side.bottom ? parent.bottom : undefined }
        width: side.cardWidth
        height: Math.min(side.height, body.implicitHeight + 40)
        Behavior on height { Anim { base: 260 } }
        radius: Theme.r(26)
        color: Theme.panel
        border.color: Theme.edge
        clip: true
        focus: true
        Keys.onEscapePressed: side.escapePressed()
        Keys.onReturnPressed: side.returnPressed()
        Keys.onEnterPressed: side.returnPressed()
        MouseArea { anchors.fill: parent; onClicked: card.forceActiveFocus() }   // clicks inside don't close it

        transformOrigin: side.bottom ? Item.BottomRight : Item.TopRight
        transform: Translate { id: shift; y: 0 }
        ParallelAnimation {
            id: opening
            NumberAnimation { target: card; property: "opacity"; from: 0; to: 1
                              duration: Motion.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard }
            NumberAnimation { target: card; property: "scale"; from: 0.94; to: 1
                              duration: Motion.ms(400); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.enter }
            NumberAnimation { target: shift; property: "y"; from: side.bottom ? 18 : -18; to: 0
                              duration: Motion.ms(400); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.enter }
        }
        ParallelAnimation {
            id: closing
            NumberAnimation { target: card; property: "opacity"; to: 0
                              duration: Motion.ms(200); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.exit }
            NumberAnimation { target: card; property: "scale"; to: 0.96
                              duration: Motion.ms(220); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.exit }
            NumberAnimation { target: shift; property: "y"; to: side.bottom ? 10 : -10
                              duration: Motion.ms(220); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.exit }
        }

        Column {
            id: body
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
            spacing: 14
        }
    }
}
