// CyberDeck OS sign-in screen (SDDM, Qt 6). Original CyberDeck design, two states:
//   resting - the wallpaper with a big clock and the date in the corner; any key or click wakes it
//   sign in - the wallpaper blurs, the user's initial, name and an underline password field
// Escape or 40 s without typing goes back to resting. Uses SDDM's own API only:
// userModel / sessionModel / sddm.login / sddm.powerOff / sddm.reboot / keyboard.capsLock.
import QtQuick
import QtQuick.Controls
import QtQuick.Effects

Rectangle {
    id: root
    width: 1280; height: 800
    color: "#0b0b0c"

    readonly property color accent: config.accent || "#6ea8ff"
    readonly property color fg: "#f3f4f6"
    readonly property color dim: "#9ca3af"
    readonly property string uiFont: "Inter"
    readonly property string iconFont: "JetBrainsMono Nerd Font"
    property bool busy: false
    property bool awake: false             // false: resting clock; true: sign-in
    // 0..1 while signing in: the card zooms out of the way and the screen dims, then the desktop
    // (CyberDeck's welcome animation) continues from the same dark colour
    property real exitT: 0
    readonly property var ease: [0.05, 0.7, 0.1, 1, 1, 1]      // arriving things slow into place

    function wake() {
        if (!awake) { awake = true; password.forceActiveFocus(); }
        idle.restart();
    }
    Timer { id: idle; interval: 40000; onTriggered: if (password.text === "" && !root.busy) root.awake = false }
    focus: true
    Keys.onPressed: event => { if (!root.awake) { root.wake(); event.accepted = true; } }
    MouseArea { anchors.fill: parent; onClicked: root.wake(); z: -1 }

    // ---------- background: the wallpaper, blurred and dimmed ----------
    Image {
        id: wall
        anchors.fill: parent
        source: config.background ? "file://" + config.background : ""
        fillMode: Image.PreserveAspectCrop
        // stays visible underneath: where the blur effect can't draw (software rendering in
        // virtual machines) the plain wallpaper still shows
    }
    MultiEffect {
        anchors.fill: wall
        source: wall
        blurEnabled: true
        blur: root.awake ? 0.6 : 0.0
        blurMax: 48
        brightness: root.awake ? -0.06 : 0.0
        Behavior on blur { NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: root.ease } }
        Behavior on brightness { NumberAnimation { duration: 420 } }
    }
    Rectangle {
        anchors.fill: parent; color: "#000000"; opacity: root.awake ? 0.28 : 0.08
        Behavior on opacity { NumberAnimation { duration: 420 } }
    }

    // ---------- clock: big in the corner while resting, smaller above the card when awake ----------
    Column {
        id: clock
        property date now: new Date()
        Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }
        // "h" is 12-hour only when AM/PM is in the same format string, so format once and split.
        property var parts: Qt.formatTime(now, "h:mm AP").split(" ")
        x: root.awake ? (root.width - width) / 2 : 64
        y: root.awake ? root.height * 0.10 : root.height - height - 84
        scale: root.awake ? 0.62 : 1
        transformOrigin: Item.Bottom
        spacing: 0
        Behavior on x { NumberAnimation { duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: root.ease } }
        Behavior on y { NumberAnimation { duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: root.ease } }
        Behavior on scale { NumberAnimation { duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: root.ease } }
        Row {
            spacing: 12
            Text {
                id: hm
                text: clock.parts[0]
                color: root.fg; font.family: root.uiFont; font.pixelSize: 150; font.weight: Font.Black
            }
            Text {
                text: clock.parts.length > 1 ? clock.parts[1] : ""
                color: root.accent; font.family: root.uiFont; font.pixelSize: 34; font.weight: Font.Bold
                anchors.baseline: hm.baseline
            }
        }
        Text {
            x: 6
            text: Qt.formatDate(clock.now, "dddd, d MMMM")
            color: root.fg; font.family: root.uiFont; font.pixelSize: 26; font.weight: Font.DemiBold
        }
    }

    Row {                              // resting hint, bottom right
        anchors.right: parent.right; anchors.bottom: parent.bottom
        anchors.rightMargin: 30; anchors.bottomMargin: 72
        spacing: 10
        opacity: root.awake ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 250 } }
        Rectangle {
            width: 10; height: 10; radius: 5; color: root.accent
            anchors.verticalCenter: parent.verticalCenter
            SequentialAnimation on opacity {
                loops: Animation.Infinite; running: !root.awake
                NumberAnimation { to: 0.25; duration: 900 }
                NumberAnimation { to: 1; duration: 900 }
            }
        }
        Text { text: "Press any key to sign in"; color: root.fg; font.family: root.uiFont; font.pixelSize: 15 }
    }

    // ---------- users (a Repeater creates every entry; the card shows the selected one) ----------
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    Repeater {
        id: users
        model: userModel
        delegate: Item {
            visible: false
            property string uName: model.name
            property string uReal: model.realName
        }
    }
    function current() { return users.count > 0 ? users.itemAt(Math.min(root.userIndex, users.count - 1)) : null }
    function stepUser(d) { if (users.count > 0) root.userIndex = (root.userIndex + d + users.count) % users.count }
    function userName() { var u = current(); return u ? u.uName : userModel.lastUser }
    function realName() {
        var u = current()
        if (!u) return userModel.lastUser
        return u.uReal !== "" ? u.uReal : u.uName
    }

    // ---------- sign-in card ----------
    Item {
        id: card
        width: 380; height: col.implicitHeight + 40
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.42 + (root.awake ? 0 : 30) - 24 * root.exitT
        opacity: (root.awake ? 1 : 0) * (1 - root.exitT)
        scale: 1 + 0.08 * root.exitT
        visible: opacity > 0
        Behavior on y { NumberAnimation { duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: root.ease } }
        Behavior on opacity { NumberAnimation { duration: 320 } }

        SequentialAnimation {
            id: shake
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: -12; duration: 50 }
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 12; duration: 70 }
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: -6; duration: 60 }
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 0; duration: 50 }
        }

        Column {
            id: col
            anchors.centerIn: parent
            width: parent.width - 56
            spacing: 14

            Rectangle {    // avatar: the user's initial in an accent ring
                anchors.horizontalCenter: parent.horizontalCenter
                width: 76; height: 76; radius: 38
                color: root.accent
                Text {
                    anchors.centerIn: parent
                    text: root.realName().charAt(0).toUpperCase()
                    color: "#0b1020"; font.family: root.uiFont; font.pixelSize: 32; font.weight: Font.Bold
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12
                Text {    // previous user (only with more than one account)
                    visible: userModel.count > 1
                    text: "‹"; color: root.dim; font.pixelSize: 26
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { root.stepUser(-1); password.forceActiveFocus() } }
                }
                Text {
                    text: root.realName()
                    color: root.fg; font.family: root.uiFont; font.pixelSize: 20; font.weight: Font.DemiBold
                }
                Text {
                    visible: userModel.count > 1
                    text: "›"; color: root.dim; font.pixelSize: 26
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { root.stepUser(1); password.forceActiveFocus() } }
                }
            }

            TextField {
                id: password
                width: parent.width; height: 44
                echoMode: TextInput.Password
                passwordCharacter: "•"
                placeholderText: "Enter your password"
                placeholderTextColor: Qt.rgba(1, 1, 1, 0.55)
                color: root.fg
                horizontalAlignment: TextInput.AlignHCenter
                font.family: root.uiFont; font.pixelSize: 16
                leftPadding: 40; rightPadding: 40
                enabled: !root.busy
                background: Item {
                    Rectangle {                 // a thin underline that widens when focused
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: password.activeFocus ? parent.width : parent.width * 0.7
                        height: 2; radius: 1
                        color: message.error !== "" ? "#ff6b81"
                             : password.text.length > 0 ? root.accent : Qt.rgba(1, 1, 1, 0.5)
                        Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    }
                }
                onAccepted: root.doLogin()
                onTextChanged: idle.restart()
                Keys.onEscapePressed: { text = ""; root.awake = false; root.forceActiveFocus(); }

                Rectangle {    // sign-in arrow
                    anchors.right: parent.right; anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32; height: 32; radius: 16
                    color: password.text.length > 0 ? root.accent : Qt.rgba(1, 1, 1, 0.08)
                    Text {
                        anchors.centerIn: parent
                        text: "→"
                        color: password.text.length > 0 ? "#0b1020" : root.dim
                        font.pixelSize: 18; font.weight: Font.Bold
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.doLogin() }
                }
            }

            Text {
                id: message
                property string error: ""
                anchors.horizontalCenter: parent.horizontalCenter
                text: error !== "" ? error : (keyboard.capsLock ? "Caps Lock is on" : "")
                color: error !== "" ? "#ff6b81" : root.accent
                font.family: root.uiFont; font.pixelSize: 13
                height: 16
            }
        }
    }

    function doLogin() {
        if (root.busy) return
        root.busy = true
        message.error = ""
        leave.start()
    }
    SequentialAnimation {                  // Enter: animate out, then sign in
        id: leave
        NumberAnimation { target: root; property: "exitT"; to: 1; duration: 520
                          easing.type: Easing.BezierSpline; easing.bezierCurve: [0.3, 0, 0.8, 0.15, 1, 1] }
        ScriptAction { script: sddm.login(root.userName(), password.text, session.currentIndex) }
    }
    NumberAnimation { id: comeBack; target: root; property: "exitT"; to: 0; duration: 380
                      easing.type: Easing.BezierSpline; easing.bezierCurve: root.ease }

    Connections {
        target: sddm
        function onLoginFailed() {
            leave.stop()
            comeBack.start()
            root.busy = false
            password.text = ""
            message.error = "Wrong password. Try again."
            shake.start()
            password.forceActiveFocus()
        }
    }
    Connections {    // typing again clears the error
        target: password
        function onTextChanged() { if (password.text !== "") message.error = "" }
    }

    // ---------- bottom bar: session (left), restart / shut down (right) ----------
    ComboBox {
        id: session
        anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 22
        width: 190; height: 36
        model: sessionModel
        textRole: "name"
        currentIndex: sessionModel.lastIndex
        font.family: root.uiFont; font.pixelSize: 13
        contentItem: Text {
            leftPadding: 14
            text: session.displayText
            color: root.dim; font: session.font
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
        background: Rectangle {
            radius: 18
            color: Qt.rgba(0.07, 0.07, 0.09, 0.62)
            border.color: Qt.rgba(1, 1, 1, 0.10)
        }
        indicator: Text {
            x: session.width - width - 14; anchors.verticalCenter: parent.verticalCenter
            text: "▾"; color: root.dim; font.pixelSize: 12
        }
        delegate: ItemDelegate {
            width: session.width
            contentItem: Text {
                text: model.name; color: root.fg; font: session.font
                verticalAlignment: Text.AlignVCenter
            }
            background: Rectangle { color: highlighted ? Qt.rgba(1, 1, 1, 0.10) : "transparent"; radius: 8 }
            highlighted: session.highlightedIndex === index
        }
        popup.background: Rectangle {
            radius: 12; color: "#15171c"; border.color: Qt.rgba(1, 1, 1, 0.12)
        }
        onActivated: password.forceActiveFocus()
    }

    Row {
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 22
        spacing: 10
        Repeater {
            model: [
                { glyph: "", label: "Restart", ok: sddm.canReboot, which: "reboot" },
                { glyph: "", label: "Shut down", ok: sddm.canPowerOff, which: "poweroff" }
            ]
            delegate: Rectangle {
                visible: modelData.ok
                width: 36; height: 36; radius: 18
                color: hover.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0.07, 0.07, 0.09, 0.62)
                border.color: Qt.rgba(1, 1, 1, 0.10)
                Text {
                    anchors.centerIn: parent
                    text: modelData.glyph
                    color: root.fg; font.family: root.iconFont; font.pixelSize: 15
                }
                ToolTip.visible: hover.containsMouse
                ToolTip.text: modelData.label
                MouseArea {
                    id: hover; anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: modelData.which === "reboot" ? sddm.reboot() : sddm.powerOff()
                }
            }
        }
    }

    Component.onCompleted: root.forceActiveFocus()

    Rectangle {                            // fades in as you sign in; the desktop starts from it
        anchors.fill: parent
        color: "#0e1014"
        opacity: root.exitT
        visible: opacity > 0
        z: 100
    }
}
