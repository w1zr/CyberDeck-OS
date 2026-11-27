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
    TodayCard {}
    Overview {}
    WallpaperPicker {}
    Menu {}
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
        target: "today"
        function toggle(): void { Popups.todayOpen = !Popups.todayOpen; }
    }
}
