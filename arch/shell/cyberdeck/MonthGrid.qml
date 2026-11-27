// A small month calendar with previous/next buttons; today is an accent circle.
import QtQuick

Column {
    id: cal
    property int month: Sys.now.getMonth()
    property int year: Sys.now.getFullYear()
    property int cell: 30
    spacing: 8

    Item {
        width: grid.width; height: 22
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDate(new Date(cal.year, cal.month, 1), "MMMM yyyy")
            color: Theme.fg
            font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Bold
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            BarText { icon: true; dim: true; text: ""
                      onClicked: { if (cal.month === 0) { cal.month = 11; cal.year--; } else cal.month--; } }
            BarText { icon: true; dim: true; text: ""
                      onClicked: { if (cal.month === 11) { cal.month = 0; cal.year++; } else cal.month++; } }
        }
    }
    Grid {
        id: grid
        columns: 7
        Repeater {
            model: ["M", "T", "W", "T", "F", "S", "S"]
            Text {
                required property var modelData
                width: cal.cell; height: 20; horizontalAlignment: Text.AlignHCenter
                text: modelData; color: Theme.fgDim
                font.family: Theme.font; font.pixelSize: 11; font.weight: Font.DemiBold
            }
        }
        Repeater {
            model: 42
            Item {
                required property int index
                readonly property int offset: (new Date(cal.year, cal.month, 1).getDay() + 6) % 7
                readonly property int day: index - offset + 1
                readonly property bool inMonth: day >= 1 && day <= new Date(cal.year, cal.month + 1, 0).getDate()
                readonly property bool today: inMonth && day === Sys.now.getDate()
                    && cal.month === Sys.now.getMonth() && cal.year === Sys.now.getFullYear()
                visible: inMonth || index < 35
                width: cal.cell; height: cal.cell - 4
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.height; height: parent.height; radius: height / 2
                    color: parent.today ? Theme.accent : "transparent"
                }
                Glyph {                                  // centred in the round "today" mark
                    anchors.centerIn: parent
                    width: parent.height; height: parent.height
                    text: parent.inMonth ? String(parent.day) : ""
                    color: parent.today ? Theme.accentFg : Theme.fg
                    family: Theme.font; size: 12
                    bold: parent.today
                }
            }
        }
    }
}
