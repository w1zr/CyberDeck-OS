// CyberDeck's password dialog for admin actions (the desktop's polkit agent): when an app asks
// for permission (pkexec, installing, changing system settings), this asks for your password.
// Enter authenticates, Esc cancels; a wrong password shakes the card and you can try again.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Polkit

Scope {
    id: root

    PolkitAgent { id: agent }
    readonly property var flow: agent.flow
    property string error: ""
    readonly property string iconSrc: flow && flow.iconName ? Quickshell.iconPath(flow.iconName, true) : ""
    property bool busy: false                  // waiting for the answer to a password

    Connections {
        target: root.flow
        ignoreUnknownSignals: true
        function onAuthenticationFailed() {
            root.busy = false;
            root.error = "Wrong password. Try again.";
            shake.restart();
            pass.text = "";
            pass.forceActiveFocus();
        }
        function onAuthenticationSucceeded() { root.busy = false; root.error = ""; }
        function onAuthenticationRequestCancelled() { root.busy = false; root.error = ""; }
        function onIsResponseRequiredChanged() {
            if (root.flow && root.flow.isResponseRequired) { root.busy = false; pass.forceActiveFocus(); }
        }
    }
    onFlowChanged: { error = ""; busy = false; pass.text = ""; }

    function submit() {
        if (!flow || !flow.isResponseRequired || busy) return;
        busy = true;
        error = "";
        flow.submit(pass.text);
        pass.text = "";
    }
    function cancel() {
        pass.text = "";
        if (flow) flow.cancelAuthenticationRequest();
    }
    // a friendlier line under the message: which part of the system is asking
    function asker(id) {
        if (!id) return "";
        const known = {
            "org.freedesktop.policykit.exec": "Run a program as administrator",
            "org.freedesktop.packagekit": "Software",
            "org.freedesktop.NetworkManager": "Network",
            "org.freedesktop.login1": "Power and sessions",
            "org.freedesktop.systemd1": "System services",
            "org.freedesktop.udisks2": "Disks",
            "org.freedesktop.hostname1": "Computer name",
            "org.freedesktop.timedate1": "Date and time",
            "org.freedesktop.locale1": "Language and keyboard",
            "org.freedesktop.accounts": "Users",
            "com.github.calamares": "Installer"
        };
        for (const k in known) if (id.startsWith(k)) return known[k];
        return "";
    }

    PanelWindow {
        id: win
        visible: agent.isActive && root.flow !== null
        screen: {
            const m = Hyprland.focusedMonitor;
            for (const s of Quickshell.screens) if (m && s.name === m.name) return s;
            return Quickshell.screens[0];
        }
        WlrLayershell.namespace: "cyberdeck-shell"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: -1
        color: "transparent"
        onVisibleChanged: if (visible) { pass.text = ""; pass.forceActiveFocus(); }

        Rectangle {
            anchors.fill: parent
            color: Config.blurOn ? Qt.rgba(0, 0, 0, 0.40) : Qt.rgba(0, 0, 0, 0.60)
            MouseArea { anchors.fill: parent }        // the dialog has to be answered
        }

        Item {                                         // shakes (the card itself plays the Reveal)
        anchors.fill: parent
        transform: Translate { id: nudge }
        Rectangle {
            id: card
            anchors.centerIn: parent
            width: 440
            height: col.implicitHeight + 52
            radius: Theme.r(26)
            color: Theme.panel
            border.color: root.error !== "" ? Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, 0.8) : Theme.edge
            Behavior on border.color { ColorAnimation { duration: Motion.ms(160) } }
            Reveal { active: win.visible; rise: 16; from: 0.94; base: 400 }

            // wrong password: a short side-to-side shake (always plays a little, even with Motion off)
            SequentialAnimation {
                id: shake
                NumberAnimation { target: nudge; property: "x"; to: -14; duration: Math.max(40, Motion.ms(50)) }
                NumberAnimation { target: nudge; property: "x"; to: 12; duration: Math.max(60, Motion.ms(70)) }
                NumberAnimation { target: nudge; property: "x"; to: -8; duration: Math.max(60, Motion.ms(70)) }
                NumberAnimation { target: nudge; property: "x"; to: 5; duration: Math.max(50, Motion.ms(60)) }
                NumberAnimation { target: nudge; property: "x"; to: 0; duration: Math.max(40, Motion.ms(50)) }
            }

            Column {
                id: col
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 26 }
                spacing: 14

                // the lock, and who's asking
                Row {
                    spacing: 14
                    width: parent.width
                    Rectangle {
                        width: 52; height: 52; radius: Theme.r(18)
                        color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                        IconImage {
                            id: appIcon
                            anchors.centerIn: parent
                            implicitSize: 30
                            source: root.iconSrc
                            visible: root.iconSrc !== ""
                        }
                        Text { anchors.centerIn: parent; visible: !appIcon.visible; text: "󰦝"
                               color: Theme.accent; font.family: Theme.iconFont; font.pixelSize: 22 }
                    }
                    Column {
                        width: parent.width - 66
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text { text: "Administrator password"; color: Theme.fg
                               font.family: Theme.font; font.pixelSize: 17; font.weight: Font.Bold }
                        Text {
                            width: parent.width; elide: Text.ElideRight
                            text: root.flow ? (root.asker(root.flow.actionId) || root.flow.actionId) : ""
                            color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 12
                        }
                    }
                }

                // what wants permission (the app's own words)
                Text {
                    width: parent.width
                    text: root.flow ? root.flow.message : ""
                    wrapMode: Text.Wrap
                    color: Theme.fg
                    font.family: Theme.font; font.pixelSize: 13
                    lineHeight: 1.15
                }

                // whose password, when more than one person can say yes
                Flow {
                    visible: root.flow !== null && root.flow.identities.length > 1
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: root.flow ? root.flow.identities : []
                        Rectangle {
                            required property var modelData
                            readonly property bool on: root.flow && root.flow.selectedIdentity === modelData
                            width: idText.implicitWidth + 24; height: 28; radius: 14
                            color: on ? Theme.accent : im.containsMouse ? Theme.hover : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.06)
                            Text { id: idText; anchors.centerIn: parent
                                   text: "󰀄 " + (parent.modelData.displayName || parent.modelData.name || "")
                                   color: parent.on ? Theme.accentFg : Theme.fg
                                   font.family: Theme.iconFont; font.pixelSize: 12 }
                            MouseArea { id: im; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: if (root.flow) root.flow.selectedIdentity = parent.modelData }
                        }
                    }
                }

                // the password
                Rectangle {
                    width: parent.width; height: 46; radius: Theme.r(16)
                    color: Theme.hover
                    border.color: root.error !== "" ? Theme.urgent : pass.activeFocus ? Theme.accent : "transparent"
                    Behavior on border.color { ColorAnimation { duration: Motion.ms(160) } }
                    Text { id: keyGlyph; x: 16; anchors.verticalCenter: parent.verticalCenter; text: "󰌆"
                           color: Theme.fgDim; font.family: Theme.iconFont; font.pixelSize: 14 }
                    TextInput {
                        id: pass
                        anchors { left: keyGlyph.right; leftMargin: 12; right: parent.right; rightMargin: 16
                                  verticalCenter: parent.verticalCenter }
                        echoMode: root.flow && root.flow.responseVisible ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "•"
                        enabled: !root.busy
                        color: Theme.fg
                        selectionColor: Theme.accent; selectedTextColor: Theme.accentFg
                        font.family: Theme.font; font.pixelSize: 15
                        clip: true
                        Keys.onReturnPressed: root.submit()
                        Keys.onEnterPressed: root.submit()
                        Keys.onEscapePressed: root.cancel()
                        Text {
                            visible: pass.text === ""
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.busy ? "Checking…"
                                  : root.flow && root.flow.inputPrompt && !/^password:?\s*$/i.test(root.flow.inputPrompt)
                                  ? root.flow.inputPrompt.replace(/:\s*$/, "") : "Password"
                            color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 15
                        }
                    }
                }

                // wrong password, or what the system says (e.g. "account locked")
                Text {
                    readonly property string extra: root.flow ? root.flow.supplementaryMessage : ""
                    visible: text !== ""
                    width: parent.width; wrapMode: Text.Wrap
                    text: root.error !== "" ? root.error : extra
                    color: root.error !== "" || (root.flow && root.flow.supplementaryIsError) ? Theme.urgent : Theme.fgDim
                    font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
                }

                // cancel / authenticate
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    Button { text: "Cancel"; onClicked: root.cancel() }
                    Button { text: root.busy ? "Checking…" : "Authenticate"; primary: true; onClicked: root.submit() }
                }
            }
        }
        }
    }

    component Button: Rectangle {
        id: b
        property string text: ""
        property bool primary: false
        signal clicked()
        width: Math.max(104, bt.implicitWidth + 32); height: 40; radius: Theme.r(14)
        color: primary ? (bm.containsMouse ? Qt.lighter(Theme.accent, 1.12) : Theme.accent)
                       : bm.containsMouse ? Theme.hover : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.06)
        Behavior on color { ColorAnimation { duration: Motion.ms(140) } }
        Text { id: bt; anchors.centerIn: parent; text: b.text; color: b.primary ? Theme.accentFg : Theme.fg
               font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Bold }
        MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: b.clicked() }
    }
}
