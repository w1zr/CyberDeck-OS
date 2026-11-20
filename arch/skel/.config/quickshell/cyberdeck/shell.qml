// CyberDeck Shell: the CyberDeck bar, Today card and desktop widgets (Quickshell).
// Started by cyberdeck-shell; settings come from CyberDeck Settings (Super+I).
import QtQuick
import Quickshell

ShellRoot {
    Variants {
        model: Quickshell.screens
        Bar {}
    }
    Variants {
        model: Quickshell.screens
        DesktopWidgets {}
    }
    TodayCard {}
}
