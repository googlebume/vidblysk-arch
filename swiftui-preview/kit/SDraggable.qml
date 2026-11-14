import QtQuick
import "SDragMaker.js" as Maker

/**
 * .draggable(payload) { preview }. Carries `items` of `type` to an SDropDestination. A refused drop and Escape: it flies back.
 * `companions`: other SDraggable of the selection, they gather under the pointer. `external`: a drag of the system with `text` or
 * `url`, for other apps too; the system draws it and Escape is its own.
 * After a drop the picture flies on with the speed of the hand to the SDraggable with the same `items` inside of the destination.
 */
Item {
    id: root
    property var items: []
    property string type: "item"
    property string text
    property url url
    property bool external: false
    property var companions: []
    property string formation: "stack" // .dragPreviewsFormation: default, stack, pile, list
    property bool leavesPlace: true // Dims the source instead of hiding it
    property bool draggable: true
    readonly property bool dragging: preview !== null
    readonly property bool carried: preview?.stage === "carried"
    property bool away: false // Its picture is under the pointer
    property bool arriving: false // Its picture is still on the way here
    property alias body: body
    default property alias content: body.data
    property SDragPreview preview: null
    property var group: []
    signal dragBegan
    signal dragEnded(string operation) // copy, move, cancel
    implicitWidth: body.childrenRect.width
    implicitHeight: body.childrenRect.height

    function begin(): void {
        if (external) { beginExternal(); return; }
        clear(); // The last one is still on the way back
        group = [root].concat(companions.filter(c => c !== root));
        const scene = Window.contentItem ?? root;
        const at = drag.mapToItem(scene, drag.startLocation.x, drag.startLocation.y);
        session.items = group.reduce((all, d) => all.concat(d.items), []);
        session.type = type;
        session.operation = "";
        session.acceptedCount = Qt.binding(() => session.items.length);
        session.done = false;
        session.landing = null;
        const homes = group.map(d => d.mapToItem(scene, 0, 0, d.width, d.height));
        preview = Maker.make(scene, { x: at.x, y: at.y, session: session, owner: root, formation: formation, homes: homes, loads: group.map(d => d.items),
            grip: Qt.point(at.x - homes[0].x, at.y - homes[0].y), bodies: group.map(d => d.body) });
        session.preview = preview;
        group.forEach(d => d.away = true);
        preview.Drag.start(Qt.CopyAction | Qt.MoveAction);
        dragBegan();
    }
    function clear(): void { // The picture has landed or is back
        group.forEach(d => { if (d) d.away = false; });
        group = [];
        const last = preview;
        preview = null;
        last?.vanish();
    }
    function beginExternal(): void {
        body.grabToImage(shot => {
            root.Drag.imageSource = shot.url;
            root.Drag.hotSpot = drag.startLocation;
            root.dragBegan();
            root.Drag.startDrag(Qt.CopyAction); // Returns after the drop
        });
    }
    function follow(): void {
        if (!carried) return;
        session.modifiers = drag.modifiers;
        const at = preview.parent.mapFromItem(null, drag.origin.x + drag.translation.x, drag.origin.y + drag.translation.y);
        preview.x = at.x;
        preview.y = at.y;
        preview.sway(drag.velocity.x);
    }
    function finish(vx: real, vy: real): void {
        if (!carried) return;
        preview.Drag.drop();
        if (session.done) preview.land(vx, vy); else preview.giveBack(vx, vy);
        if (session.done && session.operation === "copy") group.forEach(d => { if (d) d.away = false; }); // The original stays
        dragEnded(session.done ? session.operation : "cancel");
    }
    function cancel(): void {
        if (!carried) return;
        preview.Drag.cancel();
        session.operation = "";
        drag.cancel();
        preview.giveBack(0, 0);
        dragEnded("cancel");
    }
    Drag.dragType: Drag.Automatic
    Drag.supportedActions: Qt.CopyAction
    Drag.mimeData: url.toString() ? { "text/uri-list": url.toString(), "text/plain": url.toString() } : { "text/plain": text }
    Drag.onDragFinished: action => dragEnded(action === Qt.IgnoreAction ? "cancel" : "copy")
    Component.onDestruction: if (carried) preview.vanish()

    Shortcut { sequences: [StandardKey.Cancel]; enabled: root.carried; onActivated: root.cancel() }
    SDragSession { id: session; source: root }
    Item {
        anchors.fill: parent
        visible: !root.arriving // The picture takes this place at once, without a fade
        opacity: root.away ? (root.leavesPlace ? 0.3 : 0) : 1
        Behavior on opacity { enabled: root.visible; NumberAnimation { duration: Theme.duration(140) } }
        Item { id: body; anchors.fill: parent }
    }
    SDragGesture {
        id: drag
        minimumDistance: 3
        enabled: root.draggable
        cursorShape: root.carried ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onStarted: { root.begin(); root.follow(); }
        onChanged: root.follow()
        onEnded: root.finish(velocity.x, velocity.y)
    }
}
