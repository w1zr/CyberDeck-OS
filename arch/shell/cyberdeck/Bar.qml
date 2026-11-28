// CyberDeck OS desktop bar. Styles (Settings > Bar > Style):
//   island  - one floating pill in the middle: workspaces, clock, status
//   islands - three floating pills: left, centre, right
//   pills   - every module in its own floating pill
//   flat    - one solid strip across the screen edge
//   notch   - centre pill joined to the screen edge, sides float
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import Quickshell.Services.Mpris

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    readonly property string style: Config.barStyle
    readonly property bool flat: style === "flat"
    readonly property bool bottom: Config.barPosition === "bottom"
    readonly property int edge: flat || style === "notch" ? 0 : Theme.gap
    readonly property bool shown: !Config.autoHide || hover.containsMouse || Popups.todayOpen || Popups.networkOpen
                                 || Popups.bluetoothOpen || Popups.soundOpen
    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null

    WlrLayershell.namespace: "cyberdeck-shell"
    WlrLayershell.layer: WlrLayer.Top
    anchors { top: !bottom; bottom: bottom; left: true; right: true }
    implicitHeight: shown ? Theme.barHeight + edge : 6
    exclusiveZone: Config.autoHide ? 0 : Theme.barHeight + edge
    color: "transparent"
    // popups opened from the bar grow out of the clicked item (Popups.fromBar, Emerge.qml)
    Binding { target: Popups; property: "barTop"; value: bar.bottom && bar.screen ? bar.screen.height - bar.height : 0 }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    Rectangle {                                   // flat style background
        anchors.fill: parent
        visible: bar.flat && bar.shown
        color: Theme.surface
        GlassSheen { }
        Rectangle {
            anchors { left: parent.left; right: parent.right }
            anchors.top: bar.bottom ? parent.top : undefined
            anchors.bottom: bar.bottom ? undefined : parent.bottom
            height: 1
            color: Theme.line
        }
    }

    Item {
        id: content
        visible: bar.shown
        Reveal { active: bar.shown && Popups.welcomeDone; rise: bar.bottom ? 10 : -10; from: 0.98; base: 320 }
        anchors {
            fill: parent
            leftMargin: bar.flat ? 10 : Theme.gap
            rightMargin: bar.flat ? 10 : Theme.gap
            topMargin: bar.bottom ? 0 : bar.edge
            bottomMargin: bar.bottom ? bar.edge : 0
        }

        // ---------------- left ----------------
        Pill {
            id: left
            visible: bar.style !== "island"
            filled: bar.style === "islands" || bar.style === "notch"
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Pill {
                filled: bar.style === "pills"
                padding: 8
                BarText {
                    icon: true; accent: true
                    text: "⬢"
                    onClicked: mouse => mouse.button === Qt.RightButton ? Sys.run("cyberdeck-settings")
                                                                        : (Popups.menuOpen = !Popups.menuOpen)
                }
            }
            Pill {
                filled: bar.style === "pills"
                padding: 6
                visible: Config.item("workspaces")
                Workspaces {}
            }
            Pill {
                filled: bar.style === "pills"
                visible: Config.item("media") && bar.player !== null && bar.player.trackTitle !== ""
                BarText {
                    icon: true
                    text: bar.player && bar.player.isPlaying ? "" : ""
                    onClicked: bar.player.togglePlaying()
                }
                BarText {
                    dim: true
                    text: bar.player ? (bar.player.trackArtist ? bar.player.trackArtist + " - " : "") + bar.player.trackTitle : ""
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, 260)
                    onClicked: bar.player.togglePlaying()
                    onScrolled: delta => delta > 0 ? bar.player.next() : bar.player.previous()
                }
            }
        }

        // ---------------- centre ----------------
        Pill {
            id: centre
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            filled: !bar.flat
            topFlat: bar.style === "notch" && !bar.bottom
            round: bar.style === "island"
            padding: bar.style === "island" ? 16 : bar.style === "notch" ? 22 : 12
            spacing: 14

            // island: logo (apps), now playing, workspaces, date + time chip, status, weather
            Rectangle {                                     // live USB only: install CyberDeck OS
                visible: Sys.live
                anchors.verticalCenter: parent.verticalCenter
                width: installText.implicitWidth + 22
                height: Theme.barHeight - 12
                radius: height / 2
                color: installArea.containsMouse ? Theme.accent : "transparent"
                border.color: Theme.accent
                border.width: 1
                Text {
                    id: installText
                    anchors.centerIn: parent
                    text: "  Install"
                    color: installArea.containsMouse ? Theme.accentFg : Theme.accent
                    font.family: Theme.iconFont; font.pixelSize: Theme.fontSize; font.weight: Font.Bold
                }
                MouseArea { id: installArea; anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor; onClicked: Sys.run("cyberdeck-install") }
            }
            BarText {                                       // the CyberDeck Menu (Super+Space)
                visible: bar.style === "island" && Config.barMenuButton
                icon: true; accent: true
                text: ""
                onClicked: Popups.menuOpen = !Popups.menuOpen
            }
            BarText {
                visible: bar.style === "island" && bar.player !== null && Config.item("media")
                icon: true; dim: !(bar.player && bar.player.isPlaying)
                text: ""
                // the island opens with the song and its controls; right-click plays or pauses
                onClicked: mouse => mouse.button === Qt.RightButton || !Config.islandMusic
                    ? bar.player.togglePlaying() : (Popups.islandRequest = "music")
                onScrolled: delta => delta > 0 ? bar.player.next() : bar.player.previous()
            }
            Workspaces { visible: bar.style === "island" && Config.item("workspaces") }
            BarText {
                visible: bar.style === "island" && Config.barDate
                dim: true
                text: Sys.shortDate
                onClicked: Popups.todayOpen = !Popups.todayOpen
            }
            Rectangle {                                     // the time, in an accent chip
                visible: bar.style === "island"
                anchors.verticalCenter: parent.verticalCenter
                width: chipText.implicitWidth + 18
                height: Theme.barHeight - 12
                radius: height / 2
                color: Theme.accent
                Text {
                    id: chipText
                    anchors.centerIn: parent
                    text: Sys.time
                    color: Theme.accentFg
                    font.family: Theme.font; font.pixelSize: Theme.fontSize; font.weight: Font.Bold
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { Popups.fromBar(parent); Popups.todayOpen = !Popups.todayOpen; } }
            }
            BarText {
                visible: bar.style !== "island"
                text: (Config.clockDate ? Sys.shortDate + "   " : "") + Sys.time
                font.pixelSize: Theme.fontSize + 1
                font.weight: Font.Bold
                onClicked: Popups.todayOpen = !Popups.todayOpen
            }
            StatusRow { visible: bar.style === "island" }
            BarText {
                visible: bar.style === "island" && Config.item("weather") && Sys.weatherTemp !== ""
                text: Sys.weatherIcon + " " + Sys.weatherTemp
                onClicked: Popups.todayOpen = !Popups.todayOpen
            }
        }

        // ---------------- right ----------------
        Pill {
            id: right
            visible: bar.style !== "island"
            filled: bar.style === "islands" || bar.style === "notch"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Pill {
                filled: bar.style === "pills"
                visible: Config.item("weather") && Sys.weatherTemp !== ""
                BarText {
                    dim: true
                    text: Sys.weatherIcon + " " + Sys.weatherTemp
                    onClicked: Sys.run("foot --app-id cyberdeck-popup --title Weather sh -c 'curl -s --max-time 10 \"https://wttr.in/?nF\" || echo Weather is not available right now.; read _'")
                }
            }
            Pill {
                filled: bar.style === "pills"
                visible: Config.item("system")
                BarText { icon: true; dim: true; text: " " + Math.round(Sys.cpu * 100) + "%"; font.pixelSize: Theme.fontSize }
                BarText { icon: true; dim: true; text: "󰍛 " + Sys.memUsedGb.toFixed(1) + "G"; font.pixelSize: Theme.fontSize }
            }
            Pill {
                filled: bar.style === "pills"
                visible: Config.item("tray") && SystemTray.items.values.length > 0
                spacing: 8
                Repeater {
                    model: SystemTray.items
                    IconImage {
                        required property var modelData
                        anchors.verticalCenter: parent.verticalCenter
                        source: modelData.icon
                        implicitSize: 16
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: mouse => mouse.button === Qt.RightButton && parent.modelData.hasMenu
                                ? parent.modelData.display(bar, mapToItem(null, mouse.x, mouse.y).x, bar.height)
                                : parent.modelData.activate()
                        }
                    }
                }
            }
            Pill {
                filled: bar.style === "pills"
                StatusRow {}
            }
        }
    }
}
