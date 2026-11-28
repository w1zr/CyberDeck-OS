// The Today card (click the clock): calendar, weather and system gauges.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: card
    visible: Popups.todayOpen || emerge.closing
    WlrLayershell.namespace: "cyberdeck-shell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    anchors { top: Config.barPosition !== "bottom"; bottom: Config.barPosition === "bottom" }
    margins { top: Theme.barHeight + Theme.gap * 2; bottom: Theme.barHeight + Theme.gap * 2 }
    exclusiveZone: 0
    implicitWidth: 640
    implicitHeight: 330
    color: "transparent"

    HyprlandFocusGrab {
        windows: [ card ]
        active: card.visible
        onCleared: Popups.todayOpen = false
    }

    property int shownMonth: Sys.now.getMonth()
    property int shownYear: Sys.now.getFullYear()
    Connections {
        target: Popups
        function onTodayOpenChanged() { if (Popups.todayOpen) { card.shownMonth = Sys.now.getMonth(); card.shownYear = Sys.now.getFullYear(); } }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.r(20)
        color: Theme.surface
        border.color: Theme.edge
        GlassSheen { }
        focus: true
        Keys.onEscapePressed: Popups.todayOpen = false
        Emerge {                                     // grows out of the clock (Emerge.qml)
            id: emerge
            open: Popups.todayOpen
            screenX: ((card.screen ? card.screen.width : 1920) - card.width) / 2
            screenY: Config.barPosition === "bottom" ? (card.screen ? card.screen.height : 1080) - card.margins.bottom - card.height
                                                    : card.margins.top
            fallbackY: Config.barPosition === "bottom" ? card.height + 24 : -24
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 22
            spacing: 26

            // ---------- calendar ----------
            ColumnLayout {
                Layout.preferredWidth: 280
                Layout.fillHeight: true
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: Qt.formatDate(new Date(card.shownYear, card.shownMonth, 1), "MMMM yyyy")
                        color: Theme.fg
                        font.family: Theme.font; font.pixelSize: 17; font.weight: Font.Bold
                    }
                    BarText {
                        icon: true; dim: true; text: ""
                        onClicked: { if (card.shownMonth === 0) { card.shownMonth = 11; card.shownYear--; } else card.shownMonth--; }
                    }
                    BarText {
                        icon: true; dim: true; text: ""
                        onClicked: { if (card.shownMonth === 11) { card.shownMonth = 0; card.shownYear++; } else card.shownMonth++; }
                    }
                }
                Grid {
                    columns: 7
                    columnSpacing: 4
                    rowSpacing: 4
                    Repeater {
                        model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                        Text {
                            required property var modelData
                            width: 36; horizontalAlignment: Text.AlignHCenter
                            text: modelData; color: Theme.fgDim
                            font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold
                        }
                    }
                    Repeater {
                        model: 42
                        Rectangle {
                            required property int index
                            readonly property int offset: (new Date(card.shownYear, card.shownMonth, 1).getDay() + 6) % 7
                            readonly property int day: index - offset + 1
                            readonly property int days: new Date(card.shownYear, card.shownMonth + 1, 0).getDate()
                            readonly property bool inMonth: day >= 1 && day <= days
                            readonly property bool today: inMonth && day === Sys.now.getDate()
                                && card.shownMonth === Sys.now.getMonth() && card.shownYear === Sys.now.getFullYear()
                            width: 36; height: 30; radius: Theme.r(9)
                            color: today ? Theme.accent : "transparent"
                            Glyph {
                                anchors.fill: parent
                                text: parent.inMonth ? String(parent.day) : ""
                                color: parent.today ? Theme.accentFg : Theme.fg
                                family: Theme.font; size: 13
                                bold: parent.today
                            }
                        }
                    }
                }
            }

            Rectangle { Layout.fillHeight: true; width: 1; color: Theme.line }

            // ---------- time, weather, gauges ----------
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 6
                Text {
                    text: Sys.time
                    color: Theme.fg
                    font.family: Theme.font; font.pixelSize: 40; font.weight: Font.Light
                }
                Text {
                    text: Sys.date
                    color: Theme.fgDim
                    font.family: Theme.font; font.pixelSize: 14
                }
                Text {
                    visible: Sys.weatherTemp !== ""
                    Layout.topMargin: 6
                    text: Sys.weatherIcon + "  " + Sys.weatherTemp + "  ·  " + Sys.weatherDesc
                    color: Theme.fg
                    font.family: Theme.font; font.pixelSize: 14
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Item { Layout.fillHeight: true }
                Row {
                    spacing: 16
                    Ring { value: Sys.cpu; label: "CPU"; size: 84 }
                    Ring { value: Sys.mem; label: "Memory"; size: 84 }
                    Ring { value: Sys.disk; label: "Disk"; size: 84 }
                }
            }
        }
    }
}
