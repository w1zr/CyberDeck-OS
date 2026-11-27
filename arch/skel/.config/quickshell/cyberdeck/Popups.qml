// CyberDeck OS desktop: what is open right now.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool todayOpen: false
    property bool overviewOpen: false
    property bool wallpapersOpen: false
    property bool menuOpen: false
    property bool welcomeDone: true     // false while the sign-in animation plays
}
