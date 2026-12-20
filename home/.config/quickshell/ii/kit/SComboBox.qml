import QtQuick
import "SFieldTools.js" as Tools

/**
 * NSComboBox: type anything or choose. While something is typed the list shows only the options that have it, first those that begin with it.
 * `Theme.search` may add more of them.
 * Typing completes to the first option that fits; an own value is not added to the list. `ownValues: false`: Enter takes the first one found.
 */
STextField {
    id: root
    property var options: [] // Strings
    property bool completes: true
    property bool ownValues: true
    readonly property int selection: options.indexOf(text) // -1: an own value
    readonly property bool isPresented: list.item?.shown ?? false
    property bool completing: false
    signal chosen(string option)

    function found(typed: string): var {
        const wanted = Tools.fold(typed.trim());
        if (wanted === "") return options;
        const words = wanted.split(/\s+/);
        const rank = option => { const o = Tools.fold(option), at = o.indexOf(wanted); return at < 0 ? (words.every(word => o.includes(word)) ? 4 : -1) : o === wanted ? 0 : at === 0 ? 1 : o.includes(" " + wanted) ? 2 : 3; };
        const exact = options.map((option, i) => ({ option, i, rank: rank(option) })).filter(one => one.rank >= 0).sort((a, b) => a.rank - b.rank || a.i - b.i).map(one => one.option);
        return Theme.search ? [...new Set([...exact, ...Theme.search(options, typed.trim())])] : exact;
    }
    function present(choices: var): void {
        list.active = true;
        list.item.items = choices.map(o => ({ title: o, checked: o === text }));
        list.item.show();
    }
    function open(): void { // All of them
        if (!enabled || readOnly) return;
        present(options);
        list.item.current = selection;
        list.item.reveal(selection);
    }
    function mark(i: int): void { if (list.item) list.item.current = i; }
    function close(): void { list.item?.close(); }
    onEdited: inserted => {
        if (completing) return;
        const typed = text, choices = found(typed), first = choices[0] ?? "", begins = typed !== "" && Tools.fold(first).startsWith(Tools.fold(typed));
        present(choices);
        mark(typed !== "" && first !== "" && (begins && completes && inserted || !ownValues) ? 0 : -1);
        list.item.reveal(0);
        if (!completes || !inserted || !begins || first.length <= typed.length || input.cursorPosition !== input.length) return;
        completing = true;
        input.insert(typed.length, first.slice(typed.length));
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
            reserve: root.options.length * root.m.height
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
