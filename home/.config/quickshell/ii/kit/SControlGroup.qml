import QtQuick

/**
 * ControlGroup { … }: related controls as one piece.
 *
 *   SControlGroup { items: [ { icon, text, action, checked, enabled, items } , … ]; onChosen: item => … }
 *
 * controlGroupStyle: automatic (joined buttons), navigation (joined, icons only), palette (icons, one wide row, the checked one filled),
 * menu (one button that opens the items), compactMenu (one button, the items are a row of icons).
 * Inside an SMenu a group is `{ palette: [ … ], labels: true }`.
 * An item with `items` opens a menu. `checked` makes the item a toggle: change it in the action.
 */
Item {
    id: root
    property var items: []
    property string controlGroupStyle: "automatic"
    property string controlSize: "regular"
    property string buttonStyle: "bordered"
    property string label: "" // Name of the group, shown on the button of the menu styles
    property string icon: "more_horiz"
    property bool showsText: controlGroupStyle === "automatic"
    property color tint: Theme.accent
    property Item backdrop: null
    signal chosen(var item)
    readonly property bool collapsed: controlGroupStyle === "menu" || controlGroupStyle === "compactMenu"
    readonly property var m: Theme.metrics(controlSize)
    readonly property bool glass: buttonStyle === "glass"
    readonly property real radius: glass || controlGroupStyle === "palette" ? m.height / 2 : Math.min(m.radius, m.height / 2)
    implicitWidth: collapsed ? button.implicitWidth : row.implicitWidth
    implicitHeight: m.height
    opacity: enabled ? 1 : Theme.disabledOpacity
    Accessible.role: Accessible.Grouping
    Accessible.name: label

    function take(item: var): void { if (item.action) item.action(item); chosen(item); }
    function step(from: int, by: int): void { // Arrows move inside of the group
        for (let i = from + by; i >= 0 && i < parts.count; i += by) if (parts.itemAt(i).enabled) return parts.itemAt(i).forceActiveFocus(Qt.TabFocusReason);
    }
    SMenuButton {
        id: button
        visible: root.collapsed
        opacity: 1
        text: root.label; icon: root.icon; controlSize: root.controlSize; buttonStyle: root.buttonStyle; tint: root.tint; backdrop: root.backdrop
        items: !root.collapsed ? [] : root.controlGroupStyle === "compactMenu" ? [{ palette: root.items }] : root.items
        onChosen: item => root.chosen(item)
    }
    // One body below all the parts. A pulled part takes its outline along
    readonly property Item bed: glass ? glassBed : plainBed
    SGlass { id: glassBed; anchors.fill: parent; visible: !root.collapsed && root.glass; backdrop: root.backdrop; radius: root.radius; blurRadius: 14 }
    SHull {
        id: plainBed
        anchors.fill: parent
        visible: !root.collapsed && !root.glass
        radius: root.radius
        rim: Theme.dark ? 0.3 : 0.45
        borderWidth: Theme.increaseContrast ? 1 : 0; borderColor: Theme.controlBorder
    }
    Row {
        id: row
        visible: !root.collapsed
        spacing: 0
        Repeater {
            id: parts
            model: root.collapsed ? 0 : root.items.length
            SControl {
                id: part
                required property int index
                readonly property var item: root.items[index] ?? ({})
                readonly property bool first: index === 0
                readonly property bool last: index === parts.count - 1
                readonly property bool lit: item.checked === true
                readonly property bool worded: root.showsText && !!item.text
                controlSize: root.controlSize; tint: root.tint
                label: item.text ?? item.icon ?? ""
                enabled: item.enabled !== false
                role: item.checked !== undefined ? Accessible.CheckBox : item.items ? Accessible.ButtonMenu : Accessible.Button
                Accessible.checkable: item.checked !== undefined
                Accessible.checked: lit
                opacity: 1 // The plate stays whole, only the content dims
                implicitHeight: m.height
                implicitWidth: worded ? inner.implicitWidth + m.padding * 2 : Math.round(m.height * (root.controlGroupStyle === "palette" ? 1.45 : 1.2)) + (item.items ? m.icon - 4 : 0)
                z: focusVisible ? 1 : 0
                plate: shape
                intent: Theme.intentOfItem(item)
                pressColor: lit ? "transparent" : Theme.intentColor(intent)
                hull: root.bed
                onPressed: if (item.items) menu.press(part)
                onClicked: if (!item.items) root.take(item); else if (!menu.isOpen) menu.open(part)
                Keys.onRightPressed: root.step(index, 1)
                Keys.onLeftPressed: root.step(index, -1)
                SMenu { id: menu; items: part.item.items ?? []; tint: root.tint; onChosen: item => root.chosen(item) }
                Rectangle {
                    id: shape
                    property bool liquidApart: true // Already one piece with its neighbours
                    anchors.fill: parent
                    radius: root.radius
                    readonly property real roundness: root.radius * Math.min(1, part.lift * 1.6) // A part that is held gets round
                    topLeftRadius: part.first ? root.radius : roundness; bottomLeftRadius: topLeftRadius
                    topRightRadius: part.last ? root.radius : roundness; bottomRightRadius: topRightRadius
                    color: {
                        if (part.lit && part.enabled) return Theme.mix(root.tint, Theme.dark ? "#ffffff" : "#000000", part.down ? 0.2 : part.hovered ? 0.08 : 0);
                        const down = part.down || menu.isOpen;
                        return down ? part.pressFill(Qt.alpha(Theme.label, Theme.dark ? 0.16 : 0.13)) : part.hovered ? Theme.fill2 : "transparent"; // Over the common fill
                    }
                    Behavior on color { enabled: !part.down; SFade {} }
                }
                Rectangle { // Between the parts, not next to a filled one
                    visible: !part.last && !part.lit && root.items[part.index + 1]?.checked !== true
                    x: parent.width - 1; width: 1; height: Math.round(parent.height * 0.56); anchors.verticalCenter: parent.verticalCenter
                    color: Theme.separator
                }
                Item { anchors.fill: parent; anchors.margins: 1; property real radius: root.radius; SFocusRing { shown: part.focusVisible } }
                Row {
                    id: inner
                    anchors.centerIn: parent
                    spacing: part.m.gap
                    opacity: part.enabled ? 1 : Theme.disabledOpacity
                    readonly property color ink: part.lit && part.enabled ? Theme.onColor(root.tint) : part.item.role === "destructive" && !(part.down && part.tells) ? Theme.destructive : Theme.label
                    SIcon { visible: !!part.item.icon; anchors.verticalCenter: parent.verticalCenter; name: part.item.icon ?? ""; size: part.m.icon; color: inner.ink; filled: part.lit }
                    SText { visible: part.worded || !part.item.icon; anchors.verticalCenter: parent.verticalCenter; text: part.item.text ?? ""; color: inner.ink; font.pixelSize: part.m.font; font.weight: 500 }
                    SIcon { visible: !!part.item.items; anchors.verticalCenter: parent.verticalCenter; name: "keyboard_arrow_down"; size: part.m.icon - 2; leftPadding: -part.m.gap + 1; color: Qt.alpha(inner.ink, 0.7) }
                }
            }
        }
    }
}
