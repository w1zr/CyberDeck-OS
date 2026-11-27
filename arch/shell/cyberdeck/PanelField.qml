// A text field in the CyberDeck Menu's style; `secret` hides what you type (the eye shows it).
import QtQuick

Rectangle {
    id: field
    property string placeholder: ""
    property bool secret: false
    property bool reveal: false
    property alias input: ti
    signal accepted()
    signal escaped()
    height: 38; radius: Theme.r(14)
    color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.07)
    border.color: ti.activeFocus ? Theme.accent : "transparent"
    Behavior on border.color { ColorAnimation { duration: Motion.ms(160) } }
    TextInput {
        id: ti
        anchors { left: parent.left; leftMargin: 14; right: eye.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        color: Theme.fg
        selectionColor: Theme.accent; selectedTextColor: Theme.accentFg
        font.family: Theme.font; font.pixelSize: 13
        clip: true
        echoMode: field.secret && !field.reveal ? TextInput.Password : TextInput.Normal
        passwordCharacter: "•"
        inputMethodHints: field.secret ? (Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhHiddenText) : Qt.ImhNoPredictiveText
        onAccepted: field.accepted()
        Keys.onEscapePressed: field.escaped()
        Text { visible: ti.text === ""; anchors.verticalCenter: parent.verticalCenter
               text: field.placeholder; color: Theme.fgDim; font: ti.font }
    }
    Text {
        id: eye
        visible: field.secret
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        width: field.secret ? 16 : 0
        horizontalAlignment: Text.AlignHCenter
        text: String.fromCodePoint(field.reveal ? 0xF070 : 0xF06E)
        color: Theme.fgDim; font.family: Theme.iconFont; font.pixelSize: 13
        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                    onClicked: field.reveal = !field.reveal }
    }
}
