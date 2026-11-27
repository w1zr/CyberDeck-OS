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
    Picker {}                                    // the CyberDeck chooser (cyberdeck-dmenu)
    TodayCard {}
    Overview {}
    WallpaperPicker {}
    Menu {}
    NetworkPanel {}
    BluetoothPanel {}
    SoundPanel {}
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
        target: "network"                        // the bar's network icon (cyberdeck-network)
        function toggle(): void { Popups.networkOpen = !Popups.networkOpen; }
        function open(): void { Popups.networkOpen = true; }
        function close(): void { Popups.networkOpen = false; }
    }
    IpcHandler {
        target: "bluetooth"                      // the bar's Bluetooth icon (cyberdeck-bluetooth)
        function toggle(): void { Popups.bluetoothOpen = !Popups.bluetoothOpen; }
        // cyberdeck-bluetooth-agent: a pairing code to confirm or type, or the request was cancelled
        function prompt(kind: string, name: string, value: string): void { Bt.ask(kind, name, value); }
        function cancel(): void { Bt.cancelled(); }
    }
    IpcHandler {
        target: "sound"                          // the bar's volume (cyberdeck-sound)
        function toggle(): void { Popups.soundOpen = !Popups.soundOpen; }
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
