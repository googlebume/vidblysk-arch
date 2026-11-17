import QtQuick

/** A token: a piece of text that is selected and removed as one thing */
Item {
    id: root
    property string text
    property string icon
    property bool selected: false
    property bool pressed: false
    property bool hovered: false
    property bool lifted: false // Is being dragged
    property color tint: Theme.accent
    property var m: Theme.metrics("regular")
    implicitHeight: Math.round(m.height * 0.72)
    implicitWidth: row.implicitWidth + Math.round(m.font * 1.1)
    Accessible.role: Accessible.ListItem
    Accessible.name: text
    Accessible.selected: selected
    property bool fresh: false // Just added: grows from small with a bounce
    opacity: fresh ? 0 : 1
    scale: Theme.reduceMotion ? 1 : fresh ? 0.4 : lifted ? 1.06 : pressed ? 0.95 : 1
    Behavior on scale { SSpring { response: 0.3; dampingFraction: 0.55; epsilon: 0.001 } }
    Behavior on opacity { NumberAnimation { duration: Theme.duration(110) } }
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.selected ? root.tint : Theme.mix(Theme.controlBg, root.tint, root.pressed ? 0.42 : root.hovered ? 0.32 : 0.22)
        border.width: Theme.increaseContrast ? 1 : 0
        border.color: Theme.controlBorder
        Behavior on color { enabled: !root.pressed; SFade {} }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 3
        SIcon { visible: root.icon !== ""; anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: root.m.font + 1; filled: true; color: label.color }
        SText {
            id: label
            text: root.text
            width: Math.min(implicitWidth, 220)
            elide: Text.ElideRight
            font.pixelSize: root.m.font
            color: root.selected ? Theme.onColor(root.tint) : Theme.label
        }
    }
}
