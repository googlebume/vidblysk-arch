import QtQuick
import "SFieldTools.js" as Tools

/** NSComboBox: type anything or choose. Typing completes to the first option that fits; an own value is not added to the list. */
STextField {
    id: root
    property var options: [] // Strings
    property bool completes: true
    readonly property int selection: options.indexOf(text) // -1: an own value
    readonly property bool isPresented: list.item?.shown ?? false
    property bool completing: false
    signal chosen(string option)

    function open(): void {
        if (!enabled || readOnly) return;
        list.active = true;
        list.item.items = options.map(o => ({ title: o, checked: o === text }));
        list.item.show();
        list.item.current = selection;
    }
    function mark(i: int): void { if (list.item) list.item.current = i; }
    function close(): void { list.item?.close(); }
    onEdited: inserted => {
        if (completing || !completes || !inserted || input.cursorPosition !== input.length) return;
        const typed = text, i = options.findIndex(o => o.length > typed.length && Tools.fold(o).startsWith(Tools.fold(typed)));
        mark(i);
        if (i < 0) return;
        completing = true;
        input.insert(typed.length, options[i].slice(typed.length));
        completing = false;
        input.select(input.length, typed.length); // The rest is selected, so the next letter replaces it
    }
    onKeyPressed: event => {
        if (list.item?.handleKey(event)) return;
        if (event.key === Qt.Key_Down || (event.key === Qt.Key_F4 && !event.modifiers)) { open(); event.accepted = true; }
    }
    onSubmitted: { // Takes the completion with the letters of the option: "kyiv" becomes "Kyiv"
        const i = options.findIndex(o => o.toLowerCase() === text.toLowerCase());
        if (completes && i >= 0) Theme.write(root, "text", options[i]);
        input.deselect(); input.cursorPosition = input.length; close();
    }
    onActiveFocusChanged: if (!activeFocus) close()
    accessories: SFieldButton {
        anchors.verticalCenter: parent?.verticalCenter
        controlSize: root.controlSize
        icon: "expand_more"
        label: Theme.tr("Показати варіанти")
        enabled: root.enabled && !root.readOnly
        // The list opens on the press, like every menu
        onPressed: { root.input.forceActiveFocus(Qt.MouseFocusReason); root.isPresented ? root.close() : root.open(); }
    }
    Loader {
        id: list
        active: false // From the first opening
        sourceComponent: SFieldPopup {
            parent: root.frame
            controlSize: root.controlSize
            emptyText: Theme.tr("Немає варіантів")
            onChosen: (i, item) => {
                Theme.write(root, "text", item.title);
                root.dirty = true;
                root.commit();
                root.input.forceActiveFocus();
                root.input.selectAll();
                root.chosen(item.title);
            }
        }
    }
}
