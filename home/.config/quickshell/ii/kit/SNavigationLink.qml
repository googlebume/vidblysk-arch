import QtQuick

/** NavigationLink(value:) as a row with a chevron. Pushes `value` to the stack; without a stack only `clicked`. */
SControl {
    id: root
    property var stack: null
    property var value
    property string text
    property string subtitle
    property string icon
    property color iconColor: Theme.accent
    property bool current: false // Its page is open beside, in a split view
    label: text
    role: Accessible.Link
    width: parent?.width ?? implicitWidth
    implicitWidth: 200
    implicitHeight: Math.max(Theme.metrics("large").height, texts.implicitHeight + 12)
    onClicked: if (stack && value !== undefined) stack.push(value)
    plate: bed
    Rectangle {
        id: bed
        anchors.fill: parent
        radius: Theme.radius.control
        color: root.current ? Theme.selection : root.down ? Theme.fillPressed : root.hovered ? Theme.fill2 : "transparent"
        Behavior on color { enabled: !root.down; SFade {} }
        SFocusRing { shown: root.focusVisible; gap: -2 }
    }
    SIcon { id: icon_; visible: root.icon !== ""; x: 10; anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: 18; color: root.current ? Theme.selectionInk : root.iconColor }
    Column {
        id: texts
        x: root.icon !== "" ? 38 : 10
        width: chevron.x - x - 4
        anchors.verticalCenter: parent.verticalCenter
        SText { text: root.text; width: parent.width; elide: Text.ElideRight; color: root.current ? Theme.selectionInk : Theme.label }
        SText { visible: text !== ""; text: root.subtitle; style: "subheadline"; width: parent.width; elide: Text.ElideRight; color: root.current ? Theme.selectionInk : Theme.label2 }
    }
    SIcon { id: chevron; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } name: "chevron_right"; size: 17; color: root.current ? Theme.selectionInk : Theme.label3 }
}
