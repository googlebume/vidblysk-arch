import QtQuick

/**
 * DisclosureGroup("Label", isExpanded: $x) { content }. The content opens with a spring and is clipped while it moves.
 * Space or Enter toggles, Right opens, Left closes; with Alt also every group inside. disclosureGroupStyle: automatic, card
 */
Column {
    id: root
    property string label
    property string icon
    property bool isExpanded: false
    property string disclosureGroupStyle: "automatic"
    property Component labelView: null // Your own label instead of the text
    property alias controlSize: head.controlSize
    default property alias content: inner.data
    property alias spacing2: inner.spacing
    property real indent: Math.max(18, head.m.icon + 2)
    readonly property alias header: head
    signal toggled(bool isExpanded)
    width: parent?.width ?? 280
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity

    function setExpanded(open: bool, deep: bool): void {
        if (deep) inside(inner, open);
        if (isExpanded === open) return;
        isExpanded = open;
        toggled(open);
    }
    function inside(item: Item, open: bool): void {
        for (const child of item.children) if (child instanceof SDisclosureGroup) child.setExpanded(open, true); else inside(child, open);
    }

    SControl {
        id: head
        property bool alt: false
        width: parent.width
        height: Math.max(m.height, own.item ? own.item.implicitHeight + 8 : words.implicitHeight + 8)
        opacity: 1
        label: root.label
        Accessible.expandable: true
        Accessible.expanded: root.isExpanded
        onClicked: root.setExpanded(!root.isExpanded, alt)
        Keys.priority: Keys.BeforeItem
        Keys.onPressed: event => {
            alt = (event.modifiers & Qt.AltModifier) !== 0;
            if (event.key !== Qt.Key_Right && event.key !== Qt.Key_Left) { event.accepted = false; return; }
            byKeyboard = true;
            root.setExpanded(event.key === Qt.Key_Right, alt);
        }
        SListPointer { onPressedChanged: if (pressed) head.alt = (modifiers & Qt.AltModifier) !== 0 }
        plate: bed
        Rectangle {
            id: bed
            anchors.fill: parent
            anchors.leftMargin: -4; anchors.rightMargin: -4
            radius: Theme.radius.small
            color: head.down ? Theme.fillHover : head.hovered ? Theme.fill2 : "transparent"
            Behavior on color { enabled: !head.down; SFade {} }
            SFocusRing { shown: head.focusVisible; gap: -2 }
        }
        SIcon {
            id: arrow
            anchors.verticalCenter: parent.verticalCenter
            x: root.disclosureGroupStyle === "card" ? parent.width - width : -2
            name: "chevron_right"; size: head.m.icon; weight: 600; color: Theme.label2
            rotation: root.isExpanded ? 90 : 0
            Behavior on rotation { SSpring { response: 0.35; dampingFraction: 0.7 } }
        }
        readonly property real textX: root.disclosureGroupStyle === "card" ? 4 : root.indent
        SIcon { id: mark; visible: root.icon !== "" && !own.active; x: head.textX; anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: head.m.icon; color: Theme.accent }
        SText {
            id: words
            visible: !own.active
            x: head.textX + (mark.visible ? mark.width + head.m.gap + 1 : 0)
            width: parent.width - x - (root.disclosureGroupStyle === "card" ? 24 : 4)
            anchors.verticalCenter: parent.verticalCenter
            text: root.label; elide: Text.ElideRight; font.pixelSize: head.m.font
            emphasized: root.disclosureGroupStyle === "card"
        }
        Loader { id: own; active: root.labelView !== null; x: head.textX; width: parent.width - x - 24; anchors.verticalCenter: parent.verticalCenter; sourceComponent: root.labelView }
    }
    Item {
        id: body
        property real open: root.isExpanded ? 1 : 0
        width: parent.width
        height: Math.max(0, (inner.implicitHeight + 8) * open)
        visible: height > 0.5
        enabled: root.isExpanded
        clip: open < 0.999
        Behavior on open { SSpring { response: 0.35; epsilon: 0.001 } }
        Column {
            id: inner
            x: root.disclosureGroupStyle === "card" ? 4 : root.indent
            y: 4 - (1 - body.open) * 8
            width: parent.width - x
            opacity: Math.max(0, Math.min(1, body.open * 1.4 - 0.4))
            spacing: 6
        }
    }
}
