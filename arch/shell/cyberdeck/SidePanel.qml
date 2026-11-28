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
    visible: open || emerge.closing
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
        if (open) card.forceActiveFocus();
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
        GlassSheen { }
        clip: true
        focus: true
        Keys.onEscapePressed: side.escapePressed()
        Keys.onReturnPressed: side.returnPressed()
        Keys.onEnterPressed: side.returnPressed()
        MouseArea { anchors.fill: parent; onClicked: card.forceActiveFocus() }   // clicks inside don't close it

        // grows out of the bar button that opened it, shrinks back into it (Emerge.qml)
        Emerge {
            id: emerge
            open: side.open
            screenX: (side.screen ? side.screen.width : 1920) - side.margins.right - card.width
            screenY: side.bottom ? (side.screen ? side.screen.height : 1080) - side.margins.bottom - card.height
                                 : side.margins.top
            fallbackX: card.width - 60
            fallbackY: side.bottom ? card.height + 24 : -24
        }

        Column {
            id: body
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
            spacing: 14
        }
    }
}
