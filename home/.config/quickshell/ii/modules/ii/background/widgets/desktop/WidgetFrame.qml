pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.kit
import qs.modules.common
import QtQuick

/**
 * One widget on the desktop: its background, size, place and dragging. What is inside comes from a WidgetContent.
 * For a handle in the corner: stretchTo(width, height) while it is pulled, then endStretch(true), or false to give up.
 */
Item {
    id: root
    required property string modelData // The id
    required property WidgetBoard board
    required property var screen
    required property Item backdrop // The wallpaper, or null when the background has to be solid
    property WallpaperBlur blur: null // Of the layer, null when solid
    required property var place // { column, row }, undefined: no room
    property bool leaving: false // Removed from the list, and it is still seen going away. Then `faded` comes
    signal faded
    readonly property var current: board.known[modelData] ?? null
    property var last: null // A copy: the entry itself shows another one after the list has changed
    onCurrentChanged: keep()
    function keep(): void { if (current) last = JSON.parse(JSON.stringify(current)); }
    readonly property var entry: current ?? last
    readonly property string type: entry?.type ?? ""
    readonly property string size: stretch ? stretch.size : entry?.size ?? "small"
    readonly property var extent: stretch ? stretch.extent : board.shownExtent({ size }, place) // The size, or { columns, rows }
    readonly property bool free: board.isFree(entry)
    readonly property WidgetContent content: loader.item as WidgetContent
    readonly property bool clickable: (content?.clickable ?? false) && !board.readOnly

    // Of the content, where they are at rest, in px of the layer
    readonly property var presses: (content?.presses ?? []).map(one => {
        let x = box.x + margin, y = box.y + margin;
        for (let item = one.item; item && item !== content; item = item.parent) { x += item.x; y += item.y; }
        return { x, y, width: one.item.width, height: one.item.height, action: one.action, name: one.item.label ?? "" };
    })

    // An equal object comes with every change of the list, and the content would build itself again
    readonly property var values: board.valuesOf(entry)
    readonly property string optionsText: JSON.stringify(values, (key, value) => WidgetKinds.commonOptions.some(option => option.key === key) ? undefined : value)
    readonly property var options: JSON.parse(optionsText) // Of its kind only, for the content
    readonly property var look: board.lookOf(entry)

    readonly property rect box: place ? board.boxOf(screen, extent, place) : Qt.rect(0, 0, 0, 0)
    readonly property real margin: Math.round((Math.min(box.width, box.height) < 110 * Theme.textScale ? 10 : 16) * Theme.textScale)
    readonly property real radius: Theme.radius.sheet

    readonly property bool editing: board.editedScreen === screen.name
    visible: place !== undefined
    property bool settled: false // A new one gets its place a moment later and would come from the corner of the screen
    function settle(): void { settled = true; }
    onPlaceChanged: if (place) Qt.callLater(settle)
    width: stretch ? stretch.width : box.width
    height: stretch ? stretch.height : box.height
    Behavior on width { enabled: root.settled; SSpring { dampingFraction: 0.85 } }
    Behavior on height { enabled: root.settled; SSpring { dampingFraction: 0.85 } }
    x: dragging ? dragged.x : box.x
    y: dragging ? dragged.y : box.y
    z: dragging || stretch ? 1 : 0
    Behavior on x { enabled: root.settled && !root.held; SSpring { dampingFraction: 0.85 } }
    Behavior on y { enabled: root.settled && !root.held; SSpring { dampingFraction: 0.85 } }

    // It comes and goes: smaller and paler
    property bool born: false
    property bool flying: false // From the gallery it comes whole
    property real presence: born && !leaving ? 1 : 0
    Behavior on presence { NumberAnimation { duration: Theme.duration(220); easing.type: Easing.OutCubic } }
    onPresenceChanged: if (leaving && presence === 0) Qt.callLater(faded)
    opacity: flying && !leaving ? 1 : presence
    scale: Theme.reduceMotion || flying && !leaving ? 1 : 0.8 + 0.2 * presence
    enabled: !leaving

    // Dragging
    property bool dragging: false
    property bool held: false // Follows the pointer without a spring. Apart from `dragging`: the spring has to be back before x and y change
    property point dragged
    readonly property var landing: dragging ? board.landing(screen, extent, dragged.x, dragged.y, modelData) : null
    function endDrag(keep: bool): void {
        if (!dragging) return;
        const at = landing;
        if (keep && at) board.move(modelData, screen, at.column, at.row); // Before it is let go, or it would go to the old place first
        held = false;
        dragging = false;
    }

    // Stretching: the corner stays. The widget takes the nearest size that has room at once, and only leans a little after the pointer
    property var stretch: null // { size, extent, width, height, crowded }
    function stretchTo(width: real, height: real): void {
        if (dragging || !entry) return;
        if (free) { // Here any size is right: it goes with the pointer, and beyond the limits it leans
            const to = board.spanNear(modelData, width, height, extent);
            if (!to) return;
            const span = { columns: to.columns, rows: to.rows }, at = board.boxOf(screen, span, place), slack = 12 * Theme.textScale;
            const pull = far => Math.abs(far) <= slack ? far : Math.sign(far) * (slack + (Theme.reduceMotion ? 0 : 24 * (Math.abs(far) - slack) / (Math.abs(far) - slack + 120)));
            stretch = { size, extent: span, width: at.width + pull(width - at.width), height: at.height + pull(height - at.height), crowded: to.crowded };
            return;
        }
        const sizes = board.types[type].sizes, open = sizes.filter(s => s === entry.size || board.fits(modelData, s));
        const to = board.sizeNear(screen, open, width, height, size), wanted = board.sizeNear(screen, sizes, width, height, size);
        const at = board.boxOf(screen, to, place), lean = far => Theme.reduceMotion ? 0 : 24 * far / (Math.abs(far) + 120);
        stretch = { size: to, extent: to, width: at.width + lean(width - at.width), height: at.height + lean(height - at.height), crowded: wanted !== to };
    }
    function endStretch(keep: bool): void {
        if (!stretch) return;
        if (keep && free) board.stretch(modelData, stretch.extent.columns, stretch.extent.rows);
        else if (keep) board.resize(modelData, stretch.size);
        stretch = null;
    }
    readonly property bool busy: dragging || stretch !== null
    // What the layer draws under it: where it will land. null: at rest or without room
    readonly property var target: landing ? { size: extent, place: landing } : null

    Connections {
        target: GlobalStates
        function onScreenLockedChanged() {
            root.endDrag(false);
            root.endStretch(false);
        }
    }

    Accessible.role: clickable ? Accessible.Button : Accessible.Grouping
    Accessible.name: [board.types[type]?.name, content?.summary].filter(t => t).join(", ")
    Accessible.onPressAction: if (clickable) content.clicked()

    WidgetBackground {
        id: ground
        anchors.fill: parent
        shown: !(root.content?.bare ?? false)
        backdrop: root.backdrop
        blur: root.blur
        look: root.look
        edge: root.editing || root.dragging || hover.hovered
        radius: root.radius
    }

    MouseArea { // Below the content, so its own buttons go first. In the edit mode, and when it is only looked at, above it
        id: mouse
        anchors.fill: parent
        z: root.editing || root.board.readOnly ? 1 : 0
        property point grab
        property bool moved: false
        readonly property bool still: root.board.readOnly && !root.editing
        cursorShape: still ? Qt.ArrowCursor : root.dragging ? Qt.ClosedHandCursor : root.clickable && !root.editing ? Qt.PointingHandCursor : Qt.OpenHandCursor
        onPressed: event => {
            grab = Qt.point(event.x, event.y);
            moved = false;
            handles.item?.click();
        }
        onPositionChanged: event => {
            if (still || !moved && Math.hypot(event.x - grab.x, event.y - grab.y) < Application.styleHints.startDragDistance) return;
            const at = mapToItem(root.parent, event.x, event.y);
            root.dragged = Qt.point(at.x - grab.x, at.y - grab.y);
            if (!moved) root.held = root.dragging = true;
            moved = true;
        }
        onReleased: root.endDrag(true)
        onCanceled: root.endDrag(false)
        onClicked: event => {
            if (moved || root.editing || !root.clickable) return;
            root.content.clickedAt = mapToItem(root.content, event.x, event.y);
            root.content.clicked();
        }
    }

    onSizeChanged: if (settled && !content?.edgeToEdge && !content?.fluid) turn.restart()
    NumberAnimation { id: turn; target: inside; property: "opacity"; from: 0; to: 1; duration: Theme.duration(220) }
    SFieldRedacted {
        id: inside
        anchors { fill: parent; margins: root.margin }
        isRedacted: root.content?.loading ?? false
        shimmer: false // It would draw for as long as there is no network
        Item {
            width: root.width - root.margin * 2
            height: root.height - root.margin * 2
            Loader {
                id: loader
                // Laid out for a real size and scaled on the way to another one, so nothing is ever cut off. A photo and a clock with digits just fill any size
                readonly property bool fills: (root.content?.edgeToEdge || root.content?.fluid) ?? false
                width: fills ? parent.width : root.box.width - root.margin * 2
                height: fills ? parent.height : root.box.height - root.margin * 2
                transformOrigin: Item.TopLeft
                scale: root.place && !fills ? Math.min(parent.width / width, parent.height / height) : 1
                x: (parent.width - width * scale) / 2
                y: (parent.height - height * scale) / 2
                readonly property string file: WidgetKinds.sourceOf(root.type)
                onFileChanged: load()
                Component.onCompleted: load()
                function load(): void {
                    if (file === "") source = "";
                    else if (source.toString() !== file) setSource(file, { itemId: root.modelData, size: root.size, options: root.options, readOnly: root.board.readOnly, outerRadius: root.radius, margin: root.margin });
                }
                onLoaded: {
                    item.size = Qt.binding(() => root.size);
                    item.backdrop = Qt.binding(() => root.content?.bare ? null : root.look.style === "none" ? root.backdrop : ground);
                    item.options = Qt.binding(() => root.options);
                    item.outerRadius = Qt.binding(() => root.radius);
                    item.margin = Qt.binding(() => root.margin);
                    item.plated = Qt.binding(() => root.look.style !== "none");
                }
            }
        }
    }
    HoverHandler { id: hover; enabled: root.look.style === "none" }
    WidgetReadable { anchors.fill: parent; content: inside; widget: root.content; look: root.look; backdrop: root.backdrop }
    onEditingChanged: arm()
    Component.onCompleted: {
        keep();
        born = true;
        arm();
        if (place) Qt.callLater(settle);
    }
    function arm(): void { editing ? handles.setSource(Qt.resolvedUrl("WidgetHandles.qml"), { frame: root }) : handles.source = ""; }
    Loader { // The edit mode: minus, corner, keyboard
        id: handles
        anchors.fill: parent
        z: 2
    }
    /** A new one comes from this point of the layer, where it was let go */
    function arrive(x: real, y: real): void {
        if (Theme.reduceMotion) return;
        flying = true;
        settled = true;
        dragged = Qt.point(x, y);
        held = true;
        dragging = true;
        held = false;
        dragging = false;
    }
}
