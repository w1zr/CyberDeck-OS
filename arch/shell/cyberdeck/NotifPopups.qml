// Notification popups: a stack in the top-right corner, under the bar (above it when the bar is
// at the bottom: then they sit in the bottom-right corner). Newest on top; each slides in, waits
// (hovering pauses it), then slides out into the notification centre (Super+N).
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    readonly property bool bottom: Config.barPosition === "bottom"
    // only on the monitor you're using
    readonly property bool here: !Hyprland.focusedMonitor || Hyprland.focusedMonitor.name === modelData.name
    // stays up a moment after the last card leaves, so it can slide out
    readonly property bool cards: Notifs.popups.count > 0
    property bool shown: false
    onCardsChanged: if (cards) { hideTimer.stop(); shown = true; } else hideTimer.restart()
    Timer { id: hideTimer; interval: Motion.ms(320) + 40; onTriggered: win.shown = false }
    Component.onCompleted: shown = cards
    visible: here && shown && !Popups.notifOpen

    WlrLayershell.namespace: "cyberdeck-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    anchors { top: !win.bottom; bottom: win.bottom; right: true }
    margins { top: Theme.gap; bottom: Theme.gap; right: Theme.gap }
    exclusionMode: ExclusionMode.Normal          // stays clear of the bar
    exclusiveZone: 0
    implicitWidth: 400
    implicitHeight: Math.min(760, (modelData ? modelData.height : 900) - 120)
    color: "transparent"
    // only the cards take the pointer
    mask: Region { item: list.contentItem }

    ListView {
        id: list
        anchors.fill: parent
        anchors.leftMargin: 10                     // room for the swipe and the card's edge
        verticalLayoutDirection: win.bottom ? ListView.BottomToTop : ListView.TopToBottom
        spacing: 10
        interactive: false
        model: Notifs.popups

        add: Transition {
            ParallelAnimation {
                Anim { property: "x"; from: 420; to: 0; base: 420; kind: "enter" }
                Anim { property: "opacity"; from: 0; to: 1; base: 260 }
            }
        }
        remove: Transition {
            ParallelAnimation {
                Anim { property: "x"; to: 420; base: 300; kind: "exit" }
                Anim { property: "opacity"; to: 0; base: 260; kind: "exit" }
            }
        }
        displaced: Transition { Anim { properties: "x,y"; base: 320; kind: "enter" } }

        delegate: Item {
            id: slot
            required property int nid
            readonly property var notif: Notifs.byId(nid)
            width: list.width
            height: card.height
            // seconds left; 0 total = stays until dismissed (critical)
            readonly property real total: notif ? Notifs.timeoutOf(notif) * 1000 : 0
            property real remaining: total

            NotifCard {
                id: card
                width: parent.width
                notif: slot.notif
                popup: true
                visible: slot.notif !== null
                progress: slot.total > 0 && Motion.on ? slot.remaining / slot.total : -1
            }
            Timer {
                interval: 50; repeat: true
                running: slot.total > 0 && !card.hovered && slot.notif !== null && win.here
                onTriggered: {
                    slot.remaining -= interval;
                    if (slot.remaining <= 0) Notifs.hidePopup(slot.nid);
                }
            }
            // the app closed it, or it was dismissed elsewhere (not before it has shown up at all)
            property bool seen: false
            onNotifChanged: {
                if (notif) seen = true;
                else if (seen) Qt.callLater(Notifs.hidePopup, nid);
            }
            Component.onCompleted: if (notif) seen = true
        }
    }
}
