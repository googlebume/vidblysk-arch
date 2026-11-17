import QtQuick
import QtQuick.Effects
import "SAnimMath.js" as Anim

/**
 * .reorderContainer and .reorderable: items part while one is carried. `columns: 1` is a list, more is a grid.
 * The delegate reads `modelData`, `lifted`. Keyboard: arrows move the focus, Option (Alt) and arrows move the item, Escape cancels a drag.
 */
Item {
    id: root
    property var model: []
    property Component delegate
    property int columns: 1
    property real itemWidth: columns === 1 ? width : 72
    property real itemHeight: 34
    property real spacing: 4
    property real radius: Theme.radius.control
    property var order: [] // Indexes of `model` in the present order
    readonly property var values: order.map(i => model[i])
    property int carried: -1 // Index of `model`
    signal moved(int from, int to) // ReorderDifference
    implicitWidth: columns * itemWidth + (columns - 1) * spacing
    implicitHeight: { const rows = Math.ceil(model.length / columns); return rows * itemHeight + Math.max(0, rows - 1) * spacing; }
    onModelChanged: order = model.map((v, i) => i)
    Component.onCompleted: order = model.map((v, i) => i)

    function place(slot: int): point { return Qt.point((slot % columns) * (itemWidth + spacing), Math.floor(slot / columns) * (itemHeight + spacing)); }
    function put(item: int, slot: int): void {
        const next = order.filter(i => i !== item);
        next.splice(Math.max(0, Math.min(next.length, slot)), 0, item);
        order = next;
    }
    function slotAt(x: real, y: real): int { // The centre of the carried item decides
        const column = Anim.clamp(Math.round(x / (itemWidth + spacing)), 0, columns - 1), row = Math.max(0, Math.round(y / (itemHeight + spacing)));
        return Math.min(model.length - 1, row * columns + column);
    }
    function step(item: int, by: int): void {
        const from = order.indexOf(item), to = from + by;
        if (to < 0 || to >= order.length) return;
        put(item, to);
        moved(from, to);
    }
    Repeater {
        id: cells
        model: root.model
        FocusScope {
            id: cell
            required property var modelData
            required property int index
            readonly property int slot: root.order.indexOf(index)
            readonly property point home: root.place(Math.max(0, slot))
            readonly property bool lifted: root.carried === index
            property bool byKeyboard: false
            property int from: 0
            property point grab
            width: root.itemWidth; height: root.itemHeight
            x: px.value; y: py.value
            z: lifted || px.running || py.running ? (lifted ? 2 : 1) : 0
            scale: lifted && !Theme.reduceMotion ? 1.03 : 1
            Behavior on scale { SSpring { response: 0.25; epsilon: 0.001 } }
            onHomeChanged: if (!lifted) { px.target = home.x; py.target = home.y; }
            SSpringValue { id: px; target: 0; response: 0.35; dampingFraction: 0.85; Component.onCompleted: jump(cell.home.x) }
            SSpringValue { id: py; target: 0; response: 0.35; dampingFraction: 0.85; Component.onCompleted: jump(cell.home.y) }

            activeFocusOnTab: slot === 0 || activeFocus
            Accessible.role: Accessible.ListItem
            Accessible.name: typeof modelData === "string" ? modelData : modelData.title ?? ""
            onActiveFocusChanged: if (!activeFocus) byKeyboard = false
            onFocusChanged: if (focus && !drag.touching) byKeyboard = true
            Keys.onPressed: event => {
                const by = ({ [Qt.Key_Up]: -root.columns, [Qt.Key_Down]: root.columns, [Qt.Key_Left]: -1, [Qt.Key_Right]: 1 })[event.key];
                if (by === undefined || (root.columns === 1 && (event.key === Qt.Key_Left || event.key === Qt.Key_Right))) return;
                event.accepted = true;
                byKeyboard = true;
                if (event.modifiers & Qt.AltModifier) { root.step(index, by); return; }
                const next = root.order[slot + by];
                if (next !== undefined) cells.itemAt(next).forceActiveFocus(Qt.TabFocusReason);
            }
            function drop(vx: real, vy: real): void {
                if (!lifted) return;
                root.carried = -1;
                px.animateTo(home.x, vx);
                py.animateTo(home.y, vy);
                if (slot !== from) root.moved(from, slot);
            }
            function giveUp(): void {
                if (!lifted) return;
                drag.cancel();
                root.put(index, from);
                root.carried = -1;
                px.target = home.x;
                py.target = home.y;
            }
            Shortcut { sequences: [StandardKey.Cancel]; enabled: cell.lifted; onActivated: cell.giveUp() }
            SShadow { anchors.fill: parent; radius: root.radius; blur: 18; offset.y: 5; color: Theme.shadow; opacity: cell.lifted ? 0.8 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } } }
            Loader {
                anchors.fill: parent
                active: modelData !== undefined
                property var modelData: cell.modelData
                property bool lifted: cell.lifted
                property bool hovered: hover.hovered
                sourceComponent: root.delegate
            }
            Item { anchors.fill: parent; SFocusRing { shown: cell.byKeyboard && cell.activeFocus; targetRadius: root.radius } }
            HoverHandler { id: hover; cursorShape: Qt.OpenHandCursor }
            SDragGesture {
                id: drag
                minimumDistance: 3
                onBegan: { cell.forceActiveFocus(Qt.MouseFocusReason); cell.byKeyboard = false; }
                onStarted: { cell.from = cell.slot; cell.grab = Qt.point(px.value, py.value); root.carried = cell.index; }
                onChanged: {
                    if (!cell.lifted) return;
                    const x = cell.grab.x + translation.x;
                    px.track(root.columns === 1 ? Anim.rubberClamp(x, 0, 0, 120) : x); // A list moves along one axis, sideways it only gives way
                    py.track(cell.grab.y + translation.y);
                    const to = root.slotAt(px.value, py.value);
                    if (to !== cell.slot) root.put(cell.index, to);
                }
                onEnded: cell.drop(root.columns === 1 ? 0 : velocity.x, velocity.y)
            }
        }
    }
}
