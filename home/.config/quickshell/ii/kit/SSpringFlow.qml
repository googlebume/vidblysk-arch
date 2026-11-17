import QtQuick

/**
 * Items in lines, like a Flow, that live: a new one grows in, a removed one shrinks away, the others part and come together on springs.
 * `model` is a list of strings or of { id, … }; the id is the identity, so the views stay alive when the list changes.
 * The delegate reads `modelData`. A view that is carried away (SDraggable) leaves at once: its picture is already flying.
 */
Item {
    id: root
    property var model: []
    property Component delegate
    property real spacing: 6
    property real stagger: 0.035 // Between new ones, seconds
    readonly property int count: model.length
    property bool settled: false
    implicitWidth: 200
    implicitHeight: 0

    function idOf(value: var): string { return typeof value === "object" ? String(value.id) : String(value); }
    property var byId: ({})
    ListModel { id: rows }
    function find(id: string, from: int): int { for (let i = from; i < rows.count; i++) if (rows.get(i).name === id && !rows.get(i).leaving) return i; return -1; }
    function sync(): void {
        const map = {};
        for (const v of model) map[idOf(v)] = v;
        byId = map;
        let fresh = 0;
        for (let i = rows.count - 1; i >= 0; i--) {
            if (rows.get(i).leaving || byId[rows.get(i).name] !== undefined) continue;
            const cell = cells.itemAt(i);
            if (!settled || !visible || Theme.reduceMotion || !cell || cell.gone) rows.remove(i); else rows.setProperty(i, "leaving", true);
        }
        let at = 0;
        for (const value of model) {
            const id = idOf(value);
            while (at < rows.count && rows.get(at).leaving) at++;
            const now = find(id, at);
            if (now < 0) rows.insert(at, { name: id, leaving: false, order: settled ? fresh++ : -1 }); else if (now !== at) rows.move(now, at, 1);
            at++;
        }
        place();
    }
    function place(): void {
        let x = 0, y = 0, high = 0;
        for (let i = 0; i < rows.count; i++) {
            const cell = cells.itemAt(i);
            if (!cell || cell.leaving) continue;
            const w = Math.min(cell.implicitWidth, width), h = cell.implicitHeight;
            if (x > 0 && x + w > width) { x = 0; y += high + spacing; high = 0; }
            cell.home = Qt.point(x, y);
            x += w + spacing;
            high = Math.max(high, h);
        }
        implicitHeight = y + high;
    }
    onModelChanged: if (ready) sync()
    onWidthChanged: if (ready) place()
    property bool ready: false
    Component.onCompleted: { ready = true; sync(); Qt.callLater(() => settled = true); }

    Repeater {
        id: cells
        model: rows
        Item {
            id: cell
            required property int index
            required property string name
            required property bool leaving
            required property int order
            property var modelData: null
            property point home
            property bool placed: false
            readonly property Item view: holder.item
            readonly property bool gone: view?.away === true // Its picture flies already
            implicitWidth: holder.width; implicitHeight: holder.height // The size of the delegate itself
            width: Math.min(implicitWidth, root.width); height: implicitHeight
            x: px.value; y: py.value
            z: leaving ? -1 : view?.arriving ? 1 : 0
            enabled: !leaving
            scale: Theme.reduceMotion ? 1 : 0.5 + 0.5 * grown.value
            opacity: Math.min(1, grown.value * 1.5)
            onHomeChanged: { if (placed && root.settled && visible) { px.target = home.x; py.target = home.y; } else { px.jump(home.x); py.jump(home.y); } placed = true; }
            onImplicitWidthChanged: Qt.callLater(root.place)
            onImplicitHeightChanged: Qt.callLater(root.place)
            onLeavingChanged: if (leaving) { late.stop(); grown.dampingFraction = 1; grown.target = 0; }
            SSpringValue { id: px; response: 0.38; dampingFraction: 0.76 }
            SSpringValue { id: py; response: 0.38; dampingFraction: 0.76 }
            SSpringValue { id: grown; target: 1; response: 0.34; dampingFraction: 0.62; epsilon: 0.002; onSettled: if (cell.leaving) Qt.callLater(root.drop, cell.name) }
            Timer { id: late; interval: Math.max(1, cell.order * root.stagger * 1000 * Theme.slow); onTriggered: grown.target = 1 }
            Component.onCompleted: {
                modelData = Qt.binding(() => root.byId[name] ?? modelData);
                if (order < 0) return;
                grown.jump(0);
                Qt.callLater(() => { if (!cell || !grown) return; if (cell.view?.arriving) grown.jump(1); else late.start(); });
            }
            Connections { target: cell.view; ignoreUnknownSignals: true; function onArrivingChanged() { if (cell.view.arriving) { late.stop(); grown.jump(1); } } }
            Loader { id: holder; active: cell.modelData !== null; property var modelData: cell.modelData; sourceComponent: root.delegate }
        }
    }
    function drop(name: string): void { for (let i = 0; i < rows.count; i++) if (rows.get(i).leaving && rows.get(i).name === name) { rows.remove(i); return; } }
}
