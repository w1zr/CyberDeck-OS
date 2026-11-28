// CyberDeck OS live USB: the bar under the installer (Quickshell). Shows what the live USB can do:
// open the installer again, a command prompt (Super+C), Restart and Shut down.
// Restart and Shut down ask for a second click, so an install in progress isn't lost by accident.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

ShellRoot {
    id: root
    readonly property color bg: "#0e1014"
    readonly property color fg: "#e8eaf0"
    readonly property color fgDim: "#7c8494"
    readonly property color accent: "#6ea8ff"
    readonly property color accentFg: "#0b0d12"
    readonly property color danger: "#f87171"
    readonly property string font: "Inter"
    readonly property string iconFont: "JetBrainsMono Nerd Font"
    property bool installerOpen: true
    property string armed: ""            // "reboot" / "poweroff" after the first click

    function run(cmd) { Quickshell.execDetached(cmd); }

    // is the installer still open? (it can be closed with Cancel; the bar opens it again)
    Process {
        id: check
        command: ["pgrep", "-x", "calamares"]
        onExited: code => root.installerOpen = code === 0
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: check.running = true }
    Timer { id: disarm; interval: 4000; onTriggered: root.armed = "" }

    PanelWindow {
        WlrLayershell.namespace: "cyberdeck-installer-bar"
        WlrLayershell.layer: WlrLayer.Top
        anchors { bottom: true; left: true; right: true }
        implicitHeight: 76
        exclusiveZone: 70              // the installer is centred in the space above the bar
        color: "transparent"

        Rectangle {
            id: pill
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: 16
            height: 48; radius: 24
            width: row.implicitWidth + 16
            color: Qt.rgba(root.bg.r, root.bg.g, root.bg.b, 0.94)
            border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.08)

            Row {
                id: row
                anchors.centerIn: parent
                spacing: 6

                // CyberDeck mark + name
                Item {
                    width: brand.implicitWidth + 24; height: 36
                    Text {
                        id: brand; anchors.centerIn: parent
                        text: "CyberDeck OS"
                        color: root.fg; font.family: root.font; font.pixelSize: 14; font.weight: Font.DemiBold
                    }
                }
                Rectangle { width: 1; height: 22; anchors.verticalCenter: parent.verticalCenter
                            color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.12) }

                BarButton {                       // only while the installer is closed
                    visible: !root.installerOpen
                    glyph: ""; label: "Open the installer"; primary: true
                    onClicked: root.run(["cyberdeck-install"])
                }
                BarButton {
                    glyph: ""; label: "Command prompt"; keys: "Super + C"
                    onClicked: root.run(["/usr/local/share/cyberdeck-installer/prompt"])
                }
                BarButton {
                    glyph: ""
                    label: root.armed === "reboot" ? "Click again to restart" : "Restart"
                    warn: root.armed === "reboot"
                    onClicked: {
                        if (root.armed === "reboot") root.run(["systemctl", "reboot"]);
                        else { root.armed = "reboot"; disarm.restart(); }
                    }
                }
                BarButton {
                    glyph: ""
                    label: root.armed === "poweroff" ? "Click again to shut down" : "Shut down"
                    warn: root.armed === "poweroff"
                    onClicked: {
                        if (root.armed === "poweroff") root.run(["systemctl", "poweroff"]);
                        else { root.armed = "poweroff"; disarm.restart(); }
                    }
                }
            }
        }
    }

    component BarButton: Rectangle {
        id: b
        property string glyph
        property string label
        property string keys: ""
        property bool primary: false
        property bool warn: false
        signal clicked()
        height: 36; radius: 18
        width: content.implicitWidth + 28
        color: primary ? root.accent
             : warn ? Qt.rgba(root.danger.r, root.danger.g, root.danger.b, 0.18)
             : ma.containsMouse ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.08) : "transparent"
        Behavior on color { ColorAnimation { duration: 140 } }
        Row {
            id: content
            anchors.centerIn: parent
            spacing: 9
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: b.glyph
                color: b.primary ? root.accentFg : b.warn ? root.danger : root.accent
                font.family: root.iconFont; font.pixelSize: 15
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: b.label
                color: b.primary ? root.accentFg : b.warn ? root.danger : root.fg
                font.family: root.font; font.pixelSize: 13; font.weight: Font.Medium
            }
            Rectangle {                       // the keyboard shortcut, as a key cap
                visible: b.keys !== ""
                anchors.verticalCenter: parent.verticalCenter
                height: 22; radius: 6; width: keyText.implicitWidth + 14
                color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.06)
                border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.14)
                Text { id: keyText; anchors.centerIn: parent; text: b.keys
                       color: root.fgDim; font.family: root.font; font.pixelSize: 11; font.weight: Font.DemiBold }
            }
        }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
    }
}
