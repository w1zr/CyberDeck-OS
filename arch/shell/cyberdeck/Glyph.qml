// An icon glyph that is optically centred: Nerd Font symbols sit off-centre inside their text
// box (each has its own side bearings and baseline), so a plain centred Text looks pushed left,
// right, up or down inside a circle. Glyph measures the symbol's visible shape and centres that.
// Fill a shape with it:  Glyph { anchors.fill: parent; text: ""; size: 16; color: Theme.fg }
// (set `nudgeX`/`nudgeY` only for a symbol that should deliberately sit off-centre, e.g. a play
// triangle, which looks centred when moved slightly right.)
import QtQuick

Item {
    id: g
    property string text: ""
    property int size: 15
    property color color: Theme.fg
    property string family: Theme.iconFont
    property bool bold: false
    property real nudgeX: 0
    property real nudgeY: 0
    implicitWidth: size
    implicitHeight: size

    TextMetrics { id: tm; font.family: g.family; font.pixelSize: g.size; font.bold: g.bold; text: g.text }

    Text {
        id: t
        text: g.text
        color: g.color
        font.family: g.family
        font.pixelSize: g.size
        font.bold: g.bold
        // the visible shape's box (tightBoundingRect is relative to the pen position on the
        // baseline) placed in the middle of this item
        x: Math.round((g.width - tm.tightBoundingRect.width) / 2 - tm.tightBoundingRect.x + g.nudgeX)
        y: Math.round((g.height - tm.tightBoundingRect.height) / 2 - tm.tightBoundingRect.y - t.baselineOffset + g.nudgeY)
    }
}
