// The light on CyberDeck's glass (Settings > Look > Glass). Put it as the FIRST child of a
// surface Rectangle (bar, dock, menu, panel, card): it draws over the surface's colour and under
// its content.
//   edge light   a thin light around the edge, brightest along the top (Glass > Edge light)
//   liquid       a sheen across the top, light bending in at the bottom, and a lens edge: a
//                bright rim with a faint dark line just inside it, so the glass has thickness
//   pointer      liquid: a soft light under the pointer, kept inside the surface's rounded shape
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
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.16 * g.strength) }
            GradientStop { position: Math.min(0.45, 22 / Math.max(1, g.height)); color: Qt.rgba(1, 1, 1, 0.05 * g.strength) }
            GradientStop { position: 0.55; color: Qt.rgba(1, 1, 1, 0.0) }
            GradientStop { position: 0.86; color: Qt.rgba(1, 1, 1, 0.0) }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.07 * g.strength) }  // light bending in at the bottom
        }
    }

    // edge light: all the way round
    Rectangle {
        anchors.fill: parent
        radius: g.radius
        visible: g.rim > 0
        color: "transparent"
        border.width: g.liquid ? 1.5 : 1
        border.color: Qt.rgba(1, 1, 1, (g.liquid ? 0.20 : 0.10) * g.rim)
    }
    // liquid: the lens edge, a faint dark line just inside the rim (the glass's thickness)
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1.5
        radius: Math.max(0, g.radius - 1.5)
        visible: g.liquid && g.rim > 0
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, 0.22 * g.rim)
    }
    // ... and brighter along the top edge, fading towards the corners
    Rectangle {
        visible: g.rim > 0 && g.width > 2 * g.radius + 8
        x: Math.max(g.radius * 0.7, 6); y: 1
        width: g.width - 2 * x; height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.0) }
            GradientStop { position: 0.3; color: Qt.rgba(1, 1, 1, (g.liquid ? 0.55 : 0.34) * g.rim) }
            GradientStop { position: 0.7; color: Qt.rgba(1, 1, 1, (g.liquid ? 0.55 : 0.34) * g.rim) }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
        }
    }

    // pointer light (liquid glass): a soft glow under the pointer, drawn inside the surface's
    // own rounded outline (so the bar's rounded ends and the cards' corners stay round)
    HoverHandler {
        id: hov
        enabled: g.liquid && Config.glassSheen && g.pointerLight
        onPointChanged: if (glow.visible) glow.requestPaint()
    }
    Canvas {
        id: glow
        anchors.fill: parent
        visible: hov.enabled && opacity > 0
        opacity: hov.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.ms(220); easing.type: Easing.OutCubic } }
        onVisibleChanged: if (visible) requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const w = width, h = height, r = Math.min(g.radius, w / 2, h / 2);
            ctx.beginPath();                          // the surface's rounded outline
            ctx.moveTo(r, 0); ctx.lineTo(w - r, 0); ctx.arcTo(w, 0, w, r, r);
            ctx.lineTo(w, h - r); ctx.arcTo(w, h, w - r, h, r);
            ctx.lineTo(r, h); ctx.arcTo(0, h, 0, h - r, r);
            ctx.lineTo(0, r); ctx.arcTo(0, 0, r, 0, r);
            ctx.closePath();
            ctx.clip();
            const px = hov.point.position.x, py = hov.point.position.y;
            const size = Math.max(60, Math.min(140, Math.max(w, h) * 0.45));
            const grad = ctx.createRadialGradient(px, py, 0, px, py, size);
            grad.addColorStop(0, Qt.rgba(1, 1, 1, 0.16));
            grad.addColorStop(0.45, Qt.rgba(1, 1, 1, 0.065));
            grad.addColorStop(1, Qt.rgba(1, 1, 1, 0));
            ctx.fillStyle = grad;
            ctx.fillRect(0, 0, w, h);
        }
    }
}
