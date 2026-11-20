// Desktop widgets (Settings > Look > Desktop widgets): big clock, weather, system gauges and
// now playing, drawn on the desktop under your windows.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris

PanelWindow {
    id: w
    required property var modelData
    screen: modelData
    visible: Config.widgetsOn

    WlrLayershell.namespace: "cyberdeck-widgets"
    WlrLayershell.layer: WlrLayer.Bottom
    anchors { top: true; left: true }
    margins { top: Theme.barHeight + 60; left: 60 }
    exclusiveZone: 0
    implicitWidth: 420
    implicitHeight: col.implicitHeight + 10
    color: "transparent"

    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null

    Column {
        id: col
        spacing: 18

        Column {
            visible: Config.widget("clock")
            spacing: 2
            Row {
                spacing: 10
                // ("h" is 12-hour only when AM/PM is in the same format string)
                readonly property var parts: Config.clock24h ? [Qt.formatTime(Sys.now, "HH:mm"), ""]
                                                             : Qt.formatTime(Sys.now, "h:mm AP").split(" ")
                Text {
                    id: big
                    text: parent.parts[0]
                    color: Theme.fg
                    font.family: Theme.font; font.pixelSize: 88; font.weight: Font.Light
                }
                Text {
                    anchors.baseline: big.baseline
                    text: parent.parts.length > 1 ? parent.parts[1] : ""
                    color: Theme.fgDim
                    font.family: Theme.font; font.pixelSize: 24; font.weight: Font.Medium
                }
            }
            Text {
                text: Sys.date
                color: Theme.fgDim
                font.family: Theme.font; font.pixelSize: 18
            }
        }

        Rectangle {
            visible: Config.widget("weather") && Sys.weatherTemp !== ""
            width: 300; height: 70; radius: 16
            color: Theme.surface; border.color: Theme.line
            Row {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left; anchors.leftMargin: 18
                spacing: 14
                Text { text: Sys.weatherIcon; font.pixelSize: 30; anchors.verticalCenter: parent.verticalCenter }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: Sys.weatherTemp; color: Theme.fg; font.family: Theme.font; font.pixelSize: 20; font.weight: Font.Bold }
                    Text { text: Sys.weatherDesc; color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 12 }
                }
            }
        }

        Rectangle {
            visible: Config.widget("stats")
            width: 300; height: 110; radius: 16
            color: Theme.surface; border.color: Theme.line
            Row {
                anchors.centerIn: parent
                spacing: 14
                Ring { value: Sys.cpu; label: "CPU"; size: 78; thickness: 7 }
                Ring { value: Sys.mem; label: "RAM"; size: 78; thickness: 7 }
                Ring { value: Sys.disk; label: "Disk"; size: 78; thickness: 7 }
            }
        }

        Rectangle {
            visible: Config.widget("music") && w.player !== null && w.player.trackTitle !== ""
            width: 300; height: 74; radius: 16
            color: Theme.surface; border.color: Theme.line
            Row {
                anchors.fill: parent; anchors.margins: 14
                spacing: 12
                Image {
                    width: 46; height: 46
                    anchors.verticalCenter: parent.verticalCenter
                    source: w.player ? w.player.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    visible: source != ""
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 150
                    Text { width: parent.width; elide: Text.ElideRight; text: w.player ? w.player.trackTitle : ""; color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold }
                    Text { width: parent.width; elide: Text.ElideRight; text: w.player ? w.player.trackArtist : ""; color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 12 }
                }
                BarText { icon: true; text: ""; onClicked: w.player.previous() }
                BarText { icon: true; accent: true; text: w.player && w.player.isPlaying ? "" : ""; onClicked: w.player.togglePlaying() }
                BarText { icon: true; text: ""; onClicked: w.player.next() }
            }
        }
    }
}
