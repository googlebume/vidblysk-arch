import QtQuick

/**
 * Picker with .pickerStyle(.menu), NSPopUpButton: one value out of a list. The chosen item opens over the button.
 *
 *   SPopUpButton { options: ["Мала", "Велика"]; selection: page.size; onActivated: value => page.size = value }
 *
 * options: strings, or objects of SMenu: { text, value, icon, subtitle, enabled }, "-" and { section, items } too.
 * An option without `value` has its text as the value. When `selection` is not in the list, `placeholder` is shown.
 * With a binding on `selection`, write the value in onActivated: the binding then stays alive.
 */
SControl {
    id: root
    property var options: []
    property var selection
    property string placeholder: Theme.tr("Не вибрано")
    property string title: "" // Accessible name of the choice
    property string buttonStyle: "bordered" // As in SMenuButton
    property bool menuIndicator: true
    property bool hugs: false // true: as wide as the chosen text. false: as the longest, so nothing moves
    property Item backdrop: null
    property bool opaque: false // Of the menu, see SMenu
    readonly property alias menu: menu
    readonly property var current: find(options)
    readonly property string currentText: current ? textOf(current) : placeholder
    signal activated(var value)

    function textOf(o: var): string { return typeof o === "string" ? o : String(o.text ?? ""); }
    function valueOf(o: var): var { return typeof o === "string" ? o : o.value !== undefined ? o.value : o.text; }
    function isValue(o: var): bool { return typeof o === "string" ? o !== "-" : !o.divider && o.section === undefined; }
    function flat(list: var): var { return list.reduce((all, o) => all.concat(o.section !== undefined ? flat(o.items) : isValue(o) ? [o] : []), []); }
    function find(list: var): var { return flat(list).find(o => valueOf(o) === selection) ?? null; }
    function asItems(list: var): var {
        return list.map(o => o.section !== undefined ? { section: o.section, items: asItems(o.items) } : !isValue(o) ? "-"
            : Object.assign({}, typeof o === "string" ? { text: o } : o, { value: valueOf(o), checked: valueOf(o) === selection }));
    }
    function take(value: var): void {
        activated(value);
        if (selection !== value) selection = value;
    }

    plate: plate
    role: Accessible.ComboBox
    label: title === "" ? currentText : title + ": " + currentText
    readonly property bool iconed: flat(options).some(o => o.icon)
    readonly property real chevron: menuIndicator ? m.icon + 2 : 0
    implicitHeight: m.height
    implicitWidth: metrics.font.pixelSize && Math.ceil((hugs ? metrics.advanceWidth(currentText) : flat(options).reduce((w, o) => Math.max(w, metrics.advanceWidth(textOf(o))), metrics.advanceWidth(current ? "" : placeholder)))
        + (iconed ? m.icon + m.gap : 0) + chevron + m.padding * 2) + 2
    onPressed: menu.press(root, "over")
    onClicked: if (!menu.isOpen) menu.open(root, "over") // From a screen reader
    Keys.onUpPressed: menu.open(root, "over")
    Keys.onDownPressed: menu.open(root, "over")

    FontMetrics { id: metrics; font.family: Theme.fontFamily; font.pixelSize: root.m.font; font.weight: 500 }
    SMenu {
        id: menu
        opaque: root.opaque
        label: root.title || root.currentText
        tint: root.tint
        items: made ? root.asItems(root.options) : []
        minimumWidth: root.width
        sourceInset: root.m.padding
        onChosen: item => root.take(item.value)
    }
    SMenuPlate {
        id: plate
        anchors.fill: parent
        buttonStyle: root.buttonStyle; tint: root.tint; backdrop: root.backdrop
        radius: glass ? height / 2 : Math.min(root.m.radius, height / 2)
        down: root.down || menu.isOpen; hovered: root.hovered; focusShown: root.focusVisible
    }
    SIcon {
        id: glyph
        visible: !!root.current?.icon
        x: root.m.padding; anchors.verticalCenter: parent.verticalCenter
        name: root.current?.icon ?? ""; size: root.m.icon; color: plate.ink
    }
    SText {
        x: root.m.padding + (glyph.visible ? root.m.icon + root.m.gap : 0)
        width: root.width - x - root.m.padding - root.chevron
        anchors.verticalCenter: parent.verticalCenter
        text: root.currentText; elide: Text.ElideRight
        font.pixelSize: root.m.font; font.weight: 500
        color: root.current ? plate.ink : Qt.alpha(plate.ink, plate.ink.a * 0.65)
    }
    SIcon {
        visible: root.menuIndicator
        anchors { right: parent.right; rightMargin: root.m.padding - 5; verticalCenter: parent.verticalCenter }
        name: "unfold_more"; size: root.m.icon; color: Qt.alpha(plate.ink, plate.ink.a * 0.8)
    }
}
