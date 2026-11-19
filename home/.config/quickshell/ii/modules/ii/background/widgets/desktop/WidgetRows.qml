import QtQuick

/**
 * What a user can add, take out and put in another order in a widget, for a Repeater: `model: rows.model`. A delegate lives on while the
 * others change and takes its place from a WidgetSpot. `wanted` is the list of the options, `laid` the one to lay out,
 * `shown` those of it that have room. They move when the user changes the list, and when `cells`() says that a new size of the widget
 * has given another number of columns or rows. Otherwise a new size is followed at once.
 */
QtObject {
    id: root
    property var wanted: []
    property var laid: []
    property var shown: []
    property var cells: () => ""
    property string known
    property bool moving: false
    property bool ready: false
    readonly property ListModel model: ListModel {} // { kind, place, gone }
    readonly property Timer still: Timer { interval: 450; onTriggered: root.moving = false }

    onWantedChanged: if (ready) take()
    function move(): void {
        if (!ready) return;
        moving = true;
        still.restart();
    }
    function look(): void { // A place has changed
        const now = cells();
        if (now === known) return;
        known = now;
        move();
    }
    function take(): void {
        if (JSON.stringify(wanted) === JSON.stringify(laid)) return; // Another option has changed
        move(); // Before the layout knows
        laid = Array.from(wanted);
    }
    onShownChanged: if (ready && !over) Qt.callLater(sync)
    Component.onCompleted: {
        take();
        sync();
        known = cells();
        ready = true;
    }
    function find(kind: string): int {
        for (let i = 0; i < model.count; i++) if (model.get(i).kind === kind) return i;
        return -1;
    }
    property bool over: false // The widget is gone, a call that waited still comes
    Component.onDestruction: over = true
    function sync(): void {
        if (over) return;
        for (let i = model.count - 1; i >= 0; i--) {
            if (shown.includes(model.get(i).kind)) continue;
            if (moving) model.setProperty(i, "gone", true);
            else if (!model.get(i).gone) model.remove(i); // One that is on its way out goes by itself
        }
        shown.forEach((kind, place) => {
            const at = find(kind);
            if (at < 0) return model.insert(Math.min(place, model.count), { kind, place, gone: false });
            model.setProperty(at, "place", place);
            model.setProperty(at, "gone", false);
        });
    }
    function drop(kind: string): void {
        if (over) return;
        const at = find(kind);
        if (at >= 0 && model.get(at).gone) model.remove(at);
    }
}
