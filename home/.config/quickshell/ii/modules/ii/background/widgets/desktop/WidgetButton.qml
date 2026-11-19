import qs.kit
import QtQuick

/** A round button with a symbol, for the content of a widget. Put a MouseArea under it: a press on a disabled button goes on to what is below, and that is the widget. */
SControl {
    id: root
    property string icon
    property bool main: false // Has a plate at rest
    property real symbol: Math.round(20 * Math.max(1, Theme.textScale)) // As in the other widgets: each other size is another copy of the big font in memory
    implicitWidth: Math.round((main ? 36 : 28) * Math.max(1, Theme.textScale))
    implicitHeight: implicitWidth
    plate: Rectangle {
        parent: root
        anchors.fill: parent
        radius: height / 2
        color: root.down ? Theme.fillPressed : root.hovered ? Theme.fillHover : root.main ? Theme.fill : Qt.alpha(Theme.fill, 0)
        Behavior on color { enabled: !root.down; SFade {} }
        SFocusRing { shown: root.focusVisible }
    }
    SIcon { anchors.centerIn: parent; name: root.icon; size: root.symbol; filled: true; renderType: Text.NativeRendering }
}
