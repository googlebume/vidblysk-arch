import QtQuick

/** One item of an SToolbar. The glass is drawn by the toolbar, so that neighbours share it. */
SControl {
    id: root
    property SToolbarItem item
    property string labelStyle: "iconOnly" // iconOnly, titleOnly, titleAndIcon
    property real size: 36
    readonly property bool bare: item.icon === "" // Only a text
    readonly property bool titled: labelStyle === "titleOnly" || bare
    readonly property color ink: !item.enabled ? Theme.label3 : item.prominent ? Theme.onColor(item.tint) : item.toggled ? item.tint : Theme.label
    label: item.text
    tint: item.tint
    enabled: item.enabled
    opacity: 1
    implicitHeight: size + (labelStyle === "titleAndIcon" && !bare ? under.implicitHeight + 2 : 0)
    implicitWidth: titled ? Math.max(size, caption.implicitWidth + 26) : Math.max(size + 2, labelStyle === "titleAndIcon" ? under.implicitWidth + 14 : 0) + (item.menu ? 8 : 0)
    onPressed: if (item.menu) menu.press(root)
    onClicked: if (!item.menu) item.triggered()
    SMenu { id: menu; items: root.item.menu ?? []; label: root.item.text; onChosen: root.item.triggered() }
    plate: bed
    intent: item.intent
    pressColor: item.prominent ? "transparent" : Theme.intentColor(intent)
    Rectangle {
        id: bed
        readonly property real gap: 3
        x: gap; y: gap
        width: parent.width - gap * 2; height: root.size - gap * 2
        radius: height / 2
        color: root.down || menu.isOpen ? root.pressFill(Qt.alpha(root.ink, 0.18)) : root.item.toggled && !root.item.prominent ? Qt.alpha(root.item.tint, 0.18) : root.hovered ? Qt.alpha(root.ink, 0.09) : "transparent"
        Behavior on color { enabled: !root.down; SFade {} }
        SFocusRing { shown: root.focusVisible; gap: -2 }
    }
    Row {
        height: root.size
        anchors.horizontalCenter: parent.horizontalCenter
        SIcon { visible: !root.titled; name: root.item.icon; size: 19; color: root.ink; filled: root.item.toggled; anchors.verticalCenter: parent.verticalCenter }
        SText { id: caption; visible: root.titled; text: root.item.text; color: root.ink; font.weight: root.item.prominent ? 600 : 500; anchors.verticalCenter: parent.verticalCenter }
        SIcon { visible: root.item.menu !== null; name: "keyboard_arrow_down"; size: 12; weight: 600; color: Qt.alpha(root.ink, 0.6); anchors.verticalCenter: parent.verticalCenter }
    }
    SText { id: under; visible: root.labelStyle === "titleAndIcon" && !root.bare; y: root.size + 2; anchors.horizontalCenter: parent.horizontalCenter; text: root.item.text; style: "caption"; color: root.item.enabled ? Theme.label2 : Theme.label3 }
    Rectangle { // .badge
        visible: root.item.badge !== ""
        x: root.width - width - 1; y: 1
        height: Math.round(15 * Theme.textScale); width: Math.max(height, count.implicitWidth + 8); radius: height / 2
        color: Theme.red
        SText { id: count; anchors.centerIn: parent; text: root.item.badge; style: "caption"; emphasized: true; color: Theme.onColor(Theme.red) }
    }
}
