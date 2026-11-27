// CyberDeck OS desktop: what is open right now.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // asks the dynamic island to open: "music" or "volume" (the bar's music note, IPC)
    property string islandRequest: ""
    property bool todayOpen: false
    property bool overviewOpen: false
    property bool wallpapersOpen: false
    property bool menuOpen: false
    property bool notifOpen: false      // the notification centre (Super+N, the bar's bell)
    property bool welcomeDone: true     // false while the sign-in animation plays
}
