// CyberDeck OS sign-in screen (SDDM, Qt 6). Original CyberDeck design: the desktop wallpaper,
// softened, with a 12-hour clock and one glass card. Uses SDDM's own API only:
// userModel / sessionModel / sddm.login / sddm.powerOff / sddm.reboot / keyboard.capsLock.
import QtQuick
import QtQuick.Controls
import QtQuick.Effects

Rectangle {
    id: root
    width: 1280; height: 800
    color: "#0b0b0c"

    readonly property color accent: config.accent || "#22d3ee"
    readonly property color fg: "#f3f4f6"
    readonly property color dim: "#9ca3af"
    readonly property string uiFont: "Inter"
    readonly property string iconFont: "JetBrainsMono Nerd Font"
    property bool busy: false

    // ---------- background: the wallpaper, blurred and dimmed ----------
    Image {
        id: wall
        anchors.fill: parent
        source: config.background ? "file://" + config.background : ""
        fillMode: Image.PreserveAspectCrop
        visible: false
    }
    MultiEffect {
        anchors.fill: wall
        source: wall
        blurEnabled: true
        blur: 0.5
        blurMax: 40
        brightness: 0.04
    }
    Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.12 }

    // ---------- clock (12-hour) ----------
    Column {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.14
        spacing: 2
        property date now: new Date()
        // "h" is 12-hour only when AM/PM is in the same format string, so format once and split.
        property var parts: Qt.formatTime(now, "h:mm AP").split(" ")
        Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            Text {
                id: hm
                text: clock.parts[0]
                color: root.fg; font.family: root.uiFont; font.pixelSize: 96; font.weight: Font.Light
            }
            Text {
                text: clock.parts.length > 1 ? clock.parts[1] : ""
                color: root.dim; font.family: root.uiFont; font.pixelSize: 26; font.weight: Font.Medium
                anchors.baseline: hm.baseline
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.now, "dddd, MMMM d")
            color: root.dim; font.family: root.uiFont; font.pixelSize: 20
        }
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
    Rectangle {
        id: card
        width: 360; height: col.implicitHeight + 56
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.48
        radius: 22
        color: Qt.rgba(0.07, 0.07, 0.09, 0.62)
        border.color: Qt.rgba(1, 1, 1, 0.10); border.width: 1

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
                color: Qt.rgba(1, 1, 1, 0.08)
                border.color: root.accent; border.width: 2
                Text {
                    anchors.centerIn: parent
                    text: root.realName().charAt(0).toUpperCase()
                    color: root.fg; font.family: root.uiFont; font.pixelSize: 32; font.weight: Font.DemiBold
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
                placeholderText: "Password"
                placeholderTextColor: "#6b7280"
                color: root.fg
                font.family: root.uiFont; font.pixelSize: 15
                leftPadding: 16; rightPadding: 48
                enabled: !root.busy
                focus: true
                background: Rectangle {
                    radius: 12
                    color: Qt.rgba(0, 0, 0, 0.35)
                    border.width: password.activeFocus ? 2 : 1
                    border.color: password.activeFocus ? root.accent : Qt.rgba(1, 1, 1, 0.14)
                }
                onAccepted: root.doLogin()
                Keys.onEscapePressed: text = ""

                Rectangle {    // sign-in arrow
                    anchors.right: parent.right; anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32; height: 32; radius: 9
                    color: password.text.length > 0 ? root.accent : Qt.rgba(1, 1, 1, 0.08)
                    Text {
                        anchors.centerIn: parent
                        text: "→"
                        color: password.text.length > 0 ? "#0b0b0c" : root.dim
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
                color: error !== "" ? "#f87171" : "#fbbf24"
                font.family: root.uiFont; font.pixelSize: 13
                height: 16
            }
        }
    }

    function doLogin() {
        if (root.busy) return
        root.busy = true
        message.error = ""
        sddm.login(root.userName(), password.text, session.currentIndex)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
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

    Component.onCompleted: password.forceActiveFocus()
}
