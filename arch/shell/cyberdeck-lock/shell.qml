// CyberDeck lock screen (Super+L, Lock buttons, and after the idle time set in Settings).
// Uses Wayland's session-lock protocol: until the right password is entered the compositor shows
// nothing else, and if this program stopped the screen would stay locked (see cyberdeck-lock).
// The password is checked by PAM (/etc/pam.d/cyberdeck-lock), like any Linux login.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

ShellRoot {
    id: root

    property string password: ""
    property bool busy: false
    property string error: ""
    property int fails: 0
    property date now: new Date()
    property string fullName: ""

    // colours from the active CyberDeck theme
    property color bg: "#0e1014"
    property color fg: "#e8eaf0"
    property color fgDim: "#7c8494"
    property color accent: "#6ea8ff"
    property color urgent: "#ff6b81"
    property bool clock24h: false
    readonly property string home: Quickshell.env("HOME")
    readonly property string user: Quickshell.env("USER")

    FileView {
        path: root.home + "/.config/cyberdeck/colors.json"
        printErrors: false
        onLoaded: {
            try {
                const c = JSON.parse(text());
                if (c.bg) root.bg = c.bg; if (c.fg) root.fg = c.fg; if (c.fg_dim) root.fgDim = c.fg_dim;
                if (c.accent) root.accent = c.accent; if (c.urgent) root.urgent = c.urgent;
            } catch (e) {}
        }
    }
    FileView {
        path: root.home + "/.config/cyberdeck/settings.json"
        printErrors: false
        onLoaded: { try { root.clock24h = !!JSON.parse(text()).clock_24h; } catch (e) {} }
    }
    Process {                                      // "Firstname Lastname" from the account
        running: true
        command: ["sh", "-c", "getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1"]
        stdout: StdioCollector { onStreamFinished: root.fullName = text.trim() }
    }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    readonly property string greeting: {
        const h = now.getHours();
        const part = h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening";
        return part + ", " + (fullName !== "" ? fullName.split(" ")[0] : user);
    }

    function submit() {
        if (busy) return;                          // (an empty password works for accounts without one)
        busy = true;
        error = "";
        pam.start();
    }

    PamContext {
        id: pam
        configDirectory: "/etc/pam.d"
        config: "cyberdeck-lock"
        user: root.user
        onResponseRequiredChanged: if (responseRequired) respond(root.password)
        onCompleted: result => {
            root.busy = false;
            if (result === PamResult.Success) {
                root.unlocking = true;                 // the lock screen animates away first
                unlockTimer.start();
            } else {
                root.fails++;
                root.error = "Wrong password";
                root.password = "";
            }
        }
        onError: err => {
            root.busy = false;
            root.error = "Could not check the password (" + PamError.toString(err) + ")";
            root.password = "";
        }
    }
    Timer { id: quitTimer; interval: 150; onTriggered: Qt.quit() }
    property bool unlocking: false
    Timer { id: unlockTimer; interval: 460; onTriggered: { lock.locked = false; quitTimer.start(); } }
    Process {
        id: confirm
        command: ["touch", Quickshell.env("XDG_RUNTIME_DIR") + "/cyberdeck-locked"]
    }

    WlSessionLock {
        id: lock
        locked: true
        // tell cyberdeck-lock the compositor confirmed the lock (else it uses another locker)
        onSecureStateChanged: if (secure) confirm.running = true

        WlSessionLockSurface {
            id: surface
            color: root.bg

            // the wallpaper, softly blurred: drawn from a tiny copy and smoothly enlarged
            // (no shaders, so it works on every graphics setup)
            Image {
                anchors.fill: parent
                source: "file://" + root.home + "/.config/cyberdeck/lock-background"
                sourceSize: Qt.size(96, 54)
                fillMode: Image.PreserveAspectCrop
                smooth: true
                asynchronous: true
            }
            Rectangle { anchors.fill: parent; color: Qt.rgba(root.bg.r, root.bg.g, root.bg.b, 0.45) }

            Item {
                id: content
                anchors.fill: parent
                opacity: 0
                // unlocking: the clock and field rise and fade, the picture brightens back to the desktop
                states: State {
                    when: root.unlocking
                    PropertyChanges { target: content; opacity: 0; scale: 1.06 }
                }
                transitions: Transition {
                    NumberAnimation { properties: "opacity,scale"; duration: 420
                                      easing.type: Easing.BezierSpline; easing.bezierCurve: [0.3, 0, 0.8, 0.15, 1, 1] }
                }
                Component.onCompleted: fadeIn.start()
                NumberAnimation { id: fadeIn; target: content; property: "opacity"; to: 1; duration: 420
                                  easing.type: Easing.BezierSpline; easing.bezierCurve: [0.05, 0.7, 0.1, 1, 1, 1] }

                Column {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -40
                    spacing: 6

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Qt.formatDate(root.now, "dddd, d MMMM")
                        color: root.fg
                        font.family: "Inter"; font.pixelSize: 22; font.weight: Font.DemiBold
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.clock24h ? Qt.formatTime(root.now, "HH:mm")
                                            : Qt.formatTime(root.now, "h:mm AP").split(" ")[0]
                        color: root.fg
                        font.family: "Inter"; font.pixelSize: 150; font.weight: Font.Black
                    }

                    Row {                                         // avatar + greeting
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 12
                        Rectangle {
                            width: 40; height: 40; radius: 20
                            color: root.accent
                            clip: true
                            Text {
                                anchors.centerIn: parent
                                visible: face.status !== Image.Ready
                                text: (root.fullName || root.user).charAt(0).toUpperCase()
                                color: root.bg
                                font.family: "Inter"; font.pixelSize: 18; font.weight: Font.Bold
                            }
                            Image {
                                id: face
                                anchors.fill: parent
                                // your picture: ~/.face, else the one set in your account settings
                                source: "file://" + root.home + "/.face"
                                onStatusChanged: if (status === Image.Error && source.toString().indexOf("AccountsService") < 0)
                                                     source = "file:///var/lib/AccountsService/icons/" + root.user
                                fillMode: Image.PreserveAspectCrop
                                visible: status === Image.Ready
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.greeting
                            color: root.fg
                            font.family: "Inter"; font.pixelSize: 17; font.weight: Font.Medium
                        }
                    }

                    Item { width: 1; height: 18 }

                    Item {                                        // password: a thin underline
                        id: field
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 340; height: 44
                        property real shake: 0
                        transform: Translate { x: field.shake }

                        TextInput {
                            id: input
                            anchors.left: parent.left; anchors.right: parent.right
                            anchors.bottom: line.top; anchors.bottomMargin: 8
                            horizontalAlignment: TextInput.AlignHCenter
                            echoMode: TextInput.Password
                            passwordCharacter: "●"
                            color: root.fg
                            font.family: "Inter"; font.pixelSize: 18; font.letterSpacing: 3
                            focus: true
                            enabled: !root.busy
                            text: root.password
                            onTextChanged: { root.password = text; if (text !== "") root.error = ""; }
                            onAccepted: root.submit()
                            Keys.onEscapePressed: root.password = ""
                            // no caret over the "Enter your password" hint; a blinking one once typing starts
                            cursorDelegate: Rectangle {
                                width: 2; color: root.fg
                                visible: input.text !== "" && input.activeFocus
                                SequentialAnimation on opacity {
                                    loops: Animation.Infinite; running: input.text !== ""
                                    NumberAnimation { to: 1; duration: 0 }
                                    PauseAnimation { duration: 530 }
                                    NumberAnimation { to: 0; duration: 0 }
                                    PauseAnimation { duration: 530 }
                                }
                            }
                        }
                        Text {
                            anchors.centerIn: input
                            visible: input.text === ""
                            text: root.busy ? "Checking…" : "Enter your password"
                            color: root.fgDim
                            font.family: "Inter"; font.pixelSize: 15
                        }
                        Rectangle {
                            id: line
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: input.activeFocus ? parent.width : parent.width * 0.7
                            height: 2; radius: 1
                            color: root.error !== "" ? root.urgent : input.text !== "" ? root.accent : root.fgDim
                            Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }
                        SequentialAnimation {
                            id: shakeAnim
                            NumberAnimation { target: field; property: "shake"; to: -14; duration: 50 }
                            NumberAnimation { target: field; property: "shake"; to: 12; duration: 70 }
                            NumberAnimation { target: field; property: "shake"; to: -8; duration: 60 }
                            NumberAnimation { target: field; property: "shake"; to: 0; duration: 60 }
                        }
                        Connections {
                            target: root
                            function onFailsChanged() { shakeAnim.restart(); }
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.error
                        color: root.urgent
                        font.family: "Inter"; font.pixelSize: 13
                        height: 18
                    }
                }

                Row {                                             // power buttons, bottom right
                    anchors.right: parent.right; anchors.bottom: parent.bottom
                    anchors.margins: 28
                    spacing: 10
                    Repeater {
                        model: [
                            { glyph: "", cmd: "systemctl suspend", tip: "Sleep" },
                            { glyph: "", cmd: "systemctl reboot", tip: "Restart" },
                            { glyph: "", cmd: "systemctl poweroff", tip: "Shut down" }
                        ]
                        Rectangle {
                            required property var modelData
                            width: 42; height: 42; radius: 21
                            color: m.containsMouse ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.22)
                                                   : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.10)
                            Text {
                                anchors.centerIn: parent
                                text: modelData.glyph
                                color: root.fg
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16
                            }
                            MouseArea {
                                id: m
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(["sh", "-c", modelData.cmd])
                            }
                        }
                    }
                }
            }
        }
    }
}
