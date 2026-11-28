// The light on CyberDeck's glass (Settings > Look > Glass). Put it as the FIRST child of a
// surface Rectangle (bar, dock, menu, panel, card): it draws over the surface's colour and under
// its content.
//   edge light   a thin light around the edge, brightest along the top (Glass > Edge light)
//   sheen        liquid glass: light catching the top of the glass, a faint glow at the bottom
//   pointer      liquid glass: a soft light that follows the pointer over the surface
// Plain Qt Quick drawing only (no shaders), so it looks the same on every PC and in VMs.
import QtQuick

Item {
    id: g
    anchors.fill: parent
    property real radius: parent && parent.radius !== undefined ? parent.radius : 0
    property bool pointerLight: true        // a surface can turn the pointer light off
    property real strength: 1               // big surfaces (menus) a little softer
    readonly property bool liquid: Theme.liquid
    readonly property real rim: Theme.rim * strength
    visible: !Theme.solid

    // sheen: light on the top of the glass, fading out before the middle
    Rectangle {
        anchors.fill: parent
        radius: g.radius
        visible: g.liquid
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.11 * g.strength) }
            GradientStop { position: Math.min(0.45, 22 / Math.max(1, g.height)); color: Qt.rgba(1, 1, 1, 0.035 * g.strength) }
            GradientStop { position: 0.55; color: Qt.rgba(1, 1, 1, 0.0) }
            GradientStop { position: 0.88; color: Qt.rgba(1, 1, 1, 0.0) }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.045 * g.strength) }  // light bending in at the bottom
        }
    }

    // edge light: all the way round, faint
    Rectangle {
        anchors.fill: parent
        radius: g.radius
        visible: g.rim > 0
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.10 * g.rim)
    }
    // ... and brighter along the top edge, fading towards the corners
    Rectangle {
        visible: g.rim > 0 && g.width > 2 * g.radius + 8
        x: Math.max(g.radius * 0.7, 6); y: 1
        width: g.width - 2 * x; height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.0) }
            GradientStop { position: 0.3; color: Qt.rgba(1, 1, 1, 0.34 * g.rim) }
            GradientStop { position: 0.7; color: Qt.rgba(1, 1, 1, 0.34 * g.rim) }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
        }
    }

    // pointer light (liquid glass): a soft round glow under the pointer
    HoverHandler {
        id: hov
        enabled: g.liquid && Config.glassSheen && g.pointerLight
    }
    Item {
        anchors.fill: parent
        anchors.margins: 1
        clip: true
        visible: hov.enabled
        Canvas {
            id: glow
            readonly property real size: Math.max(90, Math.min(260, Math.max(g.width, g.height) * 0.9))
            width: size; height: size
            x: hov.point.position.x - size / 2
            y: hov.point.position.y - size / 2
            opacity: hov.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Motion.ms(220); easing.type: Easing.OutCubic } }
            onSizeChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const r = width / 2;
                const grad = ctx.createRadialGradient(r, r, 0, r, r, r);
                grad.addColorStop(0, Qt.rgba(1, 1, 1, 0.16));
                grad.addColorStop(0.45, Qt.rgba(1, 1, 1, 0.065));
                grad.addColorStop(1, Qt.rgba(1, 1, 1, 0));
                ctx.fillStyle = grad;
                ctx.fillRect(0, 0, width, height);
            }
        }
    }
}
