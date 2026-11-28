// A frosted card for desktop widgets.
import QtQuick

Rectangle {
    radius: Theme.r(20)
    color: Theme.surface
    border.color: Theme.edge
    border.width: 1
    GlassSheen { }
}
