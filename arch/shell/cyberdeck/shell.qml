// CyberDeck OS desktop: the CyberDeck bar, dock, Today card and desktop widgets (Quickshell).
// Started by cyberdeck-shell; settings come from CyberDeck Settings (Super+I).
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    Variants {
        model: Quickshell.screens
        Bar {}
    }
    Variants {
        model: Quickshell.screens
        DesktopWidgets {}
    }
    Variants {
        model: Quickshell.screens
        Dock {}
    }
    Variants {
        model: Quickshell.screens
        Island {}
    }
    TodayCard {}
    Overview {}
    WallpaperPicker {}
    Menu {}
    NetworkPanel {}
    Welcome {}

    // keyboard shortcuts reach the shell through IPC, e.g.
    //   qs -c cyberdeck ipc call overview toggle      (Super+Tab)
    IpcHandler {
        target: "overview"
        function toggle(): void { Popups.overviewOpen = !Popups.overviewOpen; }
    }
    IpcHandler {
        target: "menu"                           // Super+Space (cyberdeck-menu)
        function toggle(): void { Popups.menuOpen = !Popups.menuOpen; }
    }
    IpcHandler {
        target: "wallpapers"                     // Super+W (cyberdeck-wallpaper --pick)
        function toggle(): void { Popups.wallpapersOpen = !Popups.wallpapersOpen; }
    }
    IpcHandler {
        target: "island"                         // qs -c cyberdeck ipc call island open music
        function open(what: string): void { Popups.islandRequest = what; }
    }
    IpcHandler {
        target: "network"                        // the bar's network icon (cyberdeck-network)
        function toggle(): void { Popups.networkOpen = !Popups.networkOpen; }
        function open(): void { Popups.networkOpen = true; }
        function close(): void { Popups.networkOpen = false; }
    }
    IpcHandler {
        target: "today"
        function toggle(): void { Popups.todayOpen = !Popups.todayOpen; }
    }
}
