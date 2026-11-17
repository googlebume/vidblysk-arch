import QtQuick

/** SMenu on demand: nothing is created until the first opening, and a missing SMenu.qml only means that no menu appears. */
Loader {
    id: root
    property string label: ""
    readonly property bool isOpen: item?.isOpen ?? false
    active: false
    source: "SMenu.qml"
    function prepare(items: var): bool {
        active = true;
        if (!item) return false;
        item.items = items;
        if (label !== "") item.label = label;
        return true;
    }
    function openAt(target: Item, x: real, y: real, items: var): void { if (prepare(items)) item.openAt(target, x, y); }
    function open(target: Item, items: var, how: string): void { if (prepare(items)) item.open(target, how); }
    function close(): void { item?.close(); }
}
