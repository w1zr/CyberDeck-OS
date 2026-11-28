// CyberDeck OS desktop: what is open right now.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: popups
    // asks the dynamic island to open: "music" or "volume" (the bar's music note, IPC)
    property string islandRequest: ""
    property bool todayOpen: false
    property bool overviewOpen: false
    property bool wallpapersOpen: false
    property bool menuOpen: false
    property bool networkOpen: false    // the network panel (the bar's network icon)
    property bool bluetoothOpen: false  // the Bluetooth panel (the bar's Bluetooth icon)
    property bool soundOpen: false      // the sound panel (the bar's volume)
    property bool notifOpen: false      // the notification centre (Super+N, the bar's bell)
    property bool welcomeDone: true     // false while the sign-in animation plays

    // Where the last popup was opened from, in screen pixels: popups grow out of the button that
    // was clicked and shrink back into it (Emerge.qml). Opened by a shortcut or command instead,
    // there is no recent click and a popup grows from the bar's edge.
    property real originX: 0
    property real originY: 0
    property double originTime: 0
    // where the bar and dock windows start on the screen (set by Bar.qml and Dock.qml)
    property real barTop: 0
    property real dockLeft: 0
    property real dockTop: 0

    function setOrigin(x, y) { originX = x; originY = y; originTime = Date.now(); }
    // the centre of `item` (in a window whose top-left is at left, top on the screen)
    function fromItem(item, left, top) {
        if (!item) return;
        const p = item.mapToItem(null, item.width / 2, item.height / 2);
        setOrigin(left + p.x, top + p.y);
    }
    function fromBar(item) { fromItem(item, 0, barTop); }
    function fromDock(item) { fromItem(item, dockLeft, dockTop); }
    // the click that opened a popup just now, if there was one
    function recentOrigin() { return Date.now() - originTime < 700 ? Qt.point(originX, originY) : null; }
}
