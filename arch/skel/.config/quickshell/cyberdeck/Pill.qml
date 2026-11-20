// A rounded see-through container; with filled: false it is just a row (flat bar).
import QtQuick

Rectangle {
    id: pill
    default property alias content: row.data
    property bool filled: true
    property int padding: 10
    property int spacing: 8
    property bool topFlat: false        // notch style: square top corners

    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: Theme.barHeight
    radius: filled ? Theme.radius : 0
    color: filled ? Theme.surface : "transparent"
    border.width: filled ? 1 : 0
    border.color: Theme.line


    Rectangle {                         // hides the top rounding for the notch
        visible: pill.topFlat && pill.filled
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: pill.radius
        color: pill.color
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: pill.spacing
    }
}
