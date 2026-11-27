// One notification as a CyberDeck card: app icon, app and time, title, body, image and actions.
// Used by the popups (NotifPopups.qml) and the notification centre (NotifCenter.qml).
// Click: the app's default action (or just closes it). Swipe sideways or × dismisses it.
import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

Item {
    id: card
    required property var notif
    property bool compact: false           // in the centre: no app line (the group shows it)
    property bool popup: false
    property real progress: -1             // popup's time left, 0..1 (-1: no bar)
    readonly property bool hovered: hover.hovered
    signal closed()                        // gone: dismissed, or its action ran

    readonly property bool critical: notif && notif.urgency === NotificationUrgency.Critical
    readonly property bool low: notif && notif.urgency === NotificationUrgency.Low
    readonly property color mark: critical ? Theme.urgent : low ? Theme.fgDim : Theme.accent
    readonly property string icon: Notifs.iconOf(notif)
    readonly property string image: Notifs.imageOf(notif)
    readonly property var buttons: Notifs.actionsOf(notif).filter(a => a.identifier !== "default" && a.text !== "")
    readonly property bool hasDefault: Notifs.actionsOf(notif).some(a => a.identifier === "default")

    implicitWidth: 380
    implicitHeight: body.height

    function dismiss() { Notifs.dismiss(notif); card.closed(); }
    function activate() {
        if (hasDefault && Notifs.invoke(notif, "default")) card.closed();
        else dismiss();
    }

    Rectangle {
        id: body
        width: card.width
        height: content.height + 28
        radius: Theme.r(card.compact ? 16 : 20)
        color: card.compact ? (hover.hovered ? Theme.hover : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.05))
                            : Theme.panel
        border.width: card.critical ? 1.5 : 1
        border.color: card.critical ? Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, 0.85)
                                    : card.compact ? "transparent" : Theme.edge
        opacity: 1 - Math.min(0.7, Math.abs(x) / (card.width * 1.1))
        clip: true
        Behavior on color { ColorAnimation { duration: Motion.ms(140) } }

        // swipe sideways to dismiss; let go early and it springs back
        DragHandler {
            id: drag
            target: body
            yAxis.enabled: false
            xAxis.minimum: -card.width; xAxis.maximum: card.width
            onActiveChanged: if (!active) {
                if (Math.abs(body.x) > card.width * 0.3) away.restart();
                else back.restart();
            }
        }
        Anim { id: back; target: body; property: "x"; to: 0; base: 260; kind: "enter" }
        SequentialAnimation {
            id: away
            Anim { target: body; property: "x"; to: body.x > 0 ? card.width + 20 : -card.width - 20; base: 200; kind: "exit" }
            ScriptAction { script: card.dismiss() }
        }
        HoverHandler { id: hover }
        TapHandler {
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onTapped: (point, button) => button === Qt.RightButton ? card.dismiss() : card.activate()
        }

        // urgency stripe
        Rectangle {
            visible: !card.compact
            x: 0; width: 4; radius: 2
            anchors { top: parent.top; bottom: parent.bottom; topMargin: 16; bottomMargin: 16 }
            color: card.mark
        }

        Column {
            id: content
            x: 16; y: 14
            width: parent.width - 32
            spacing: 8

            // app line: icon, name, time, ×
            Item {
                width: parent.width
                height: card.compact ? 0 : 20
                visible: !card.compact
                Rectangle {
                    id: appBadge
                    width: 20; height: 20; radius: Theme.r(6)
                    color: Qt.rgba(card.mark.r, card.mark.g, card.mark.b, 0.18)
                    IconImage { anchors.fill: parent; anchors.margins: 1; source: card.icon; visible: card.icon !== "" }
                    Text { anchors.centerIn: parent; visible: card.icon === ""; text: card.critical ? "󰀦" : "󰂚"
                           color: card.mark; font.family: Theme.iconFont; font.pixelSize: 11 }
                }
                Text {
                    anchors { left: appBadge.right; leftMargin: 8; verticalCenter: parent.verticalCenter
                              right: when.left; rightMargin: 8 }
                    text: card.notif ? Notifs.appName(card.notif) : ""
                    elide: Text.ElideRight
                    color: card.critical ? Theme.urgent : Theme.fgDim
                    font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold
                    font.capitalization: Font.AllUppercase; font.letterSpacing: 0.6
                }
                Text {
                    id: when
                    anchors { right: x1.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    text: card.notif ? Notifs.ago(card.notif.id) : ""
                    color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 11
                }
                CloseButton { id: x1; shown: hover.hovered || card.critical; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                              onClicked: card.dismiss() }
            }

            // title, body, image
            Item {
                width: parent.width
                height: Math.max(texts.height, thumb.visible ? thumb.height : 0)
                Column {
                    id: texts
                    anchors.left: parent.left
                    anchors.right: thumb.visible ? thumb.left : (card.compact ? x2.left : parent.right)
                    anchors.rightMargin: thumb.visible || card.compact ? 10 : 0
                    spacing: 3
                    Text {
                        width: parent.width
                        text: card.notif ? card.notif.summary : ""
                        visible: text !== ""
                        elide: Text.ElideRight
                        maximumLineCount: 2; wrapMode: Text.Wrap
                        color: Theme.fg
                        font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Bold
                    }
                    Text {
                        width: parent.width
                        text: card.notif ? card.notif.body : ""
                        visible: text !== ""
                        textFormat: Text.StyledText
                        elide: Text.ElideRight
                        maximumLineCount: card.compact ? 3 : 5; wrapMode: Text.Wrap
                        color: card.low ? Theme.fgDim : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.82)
                        linkColor: Theme.accent
                        font.family: Theme.font; font.pixelSize: 12
                        onLinkActivated: link => Quickshell.execDetached(["xdg-open", link])
                    }
                }
                Rectangle {                    // (not ClippingRectangle: its shader can't draw in software)
                    id: thumb
                    anchors.right: card.compact ? x2.left : parent.right
                    anchors.rightMargin: card.compact ? 8 : 0
                    width: 52; height: 52; radius: Theme.r(12)
                    clip: true
                    color: Theme.hover
                    visible: card.image !== "" && pic.status !== Image.Error
                    Image { id: pic; anchors.fill: parent; source: card.image; fillMode: Image.PreserveAspectCrop
                            asynchronous: true; sourceSize: Qt.size(104, 104) }
                }
                CloseButton { id: x2; shown: hover.hovered || card.critical; visible: card.compact; anchors.right: parent.right; anchors.top: parent.top
                              onClicked: card.dismiss() }
            }

            // action buttons
            Row {
                visible: card.buttons.length > 0
                width: parent.width
                spacing: 6
                Repeater {
                    model: card.buttons
                    Rectangle {
                        required property var modelData
                        width: (parent.width - 6 * (card.buttons.length - 1)) / card.buttons.length
                        height: 30; radius: Theme.r(10)
                        color: ab.containsMouse ? Theme.accent : Theme.hover
                        Behavior on color { ColorAnimation { duration: Motion.ms(120) } }
                        Text { anchors.centerIn: parent; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter
                               elide: Text.ElideRight; text: parent.modelData.text
                               color: ab.containsMouse ? Theme.accentFg : Theme.fg
                               font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold }
                        MouseArea { id: ab; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { Notifs.invoke(card.notif, parent.modelData.identifier); card.closed(); } }
                    }
                }
            }
        }

        // time left (popups)
        Rectangle {
            visible: card.progress >= 0
            anchors { left: parent.left; bottom: parent.bottom; leftMargin: 16; bottomMargin: 6 }
            height: 2; radius: 1
            width: (parent.width - 32) * Math.max(0, card.progress)
            color: Qt.rgba(card.mark.r, card.mark.g, card.mark.b, 0.6)
        }
    }

    component CloseButton: Rectangle {
        property bool shown: false
        signal clicked()
        width: 20; height: 20; radius: 10
        color: cm.containsMouse ? Theme.hover : "transparent"
        opacity: shown ? 1 : 0
        enabled: shown
        Behavior on opacity { Anim { base: 140 } }
        Text { anchors.centerIn: parent; text: "󰅖"; color: Theme.fgDim; font.family: Theme.iconFont; font.pixelSize: 12 }
        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: parent.clicked() }
    }
}
