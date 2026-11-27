// CyberDeck OS desktop: the CyberDeck bar, dock, Today card and desktop widgets (Quickshell).
// Started by cyberdeck-shell; settings come from CyberDeck Settings (Super+I).
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    Variants {
        model: Config.desktop ? Quickshell.screens : []
        Bar {}
    }
    Variants {
        model: Config.desktop ? Quickshell.screens : []
        DesktopWidgets {}
    }
    Variants {
        model: Config.desktop ? Quickshell.screens : []
        Dock {}
    }
    Variants {
        model: Config.desktop ? Quickshell.screens : []
        Island {}
    }
    Variants {
        model: Config.desktop ? Quickshell.screens : []
        InfiniteDesktop {}
    }
    TodayCard {}
    Overview {}
    WallpaperPicker {}
    Menu {}
    Welcome {}
    // notifications and admin passwords (also with Waybar as the bar)
    Variants {
        model: Quickshell.screens
        NotifPopups {}
    }
    NotifCenter {}
    PolkitDialog {}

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
        target: "notifications"                  // Super+N, the bar's bell (cyberdeck-notify)
        function toggle(): void { Popups.notifOpen = !Popups.notifOpen; }
        function open(): void { Popups.notifOpen = true; }
        function close(): void { Popups.notifOpen = false; }
        function dnd(): void { Notifs.setDnd(!Notifs.dnd); }
        function clear(): void { Notifs.clearAll(); }
        function status(): string { return Notifs.waybarStatus; }
    }
    IpcHandler {
        target: "today"
        function toggle(): void { Popups.todayOpen = !Popups.todayOpen; }
    }
}
