pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import qs.kit
import QtQuick
import QtQuick.Layouts

import qs.modules.ii.sidebarRight.quickToggles.androidStyle // Makes the types there known to the loaders

/**
 * Quick toggles as tiles on a grid. In the edit mode tiles are dragged: within the grid to reorder them, below the line to
 * remove them, from there back up to add them. While a tile is held, `draft` is the list as it would be if it was dropped now.
 * Every tile exists once and flies to its place in `plan`, so nothing is created anew when the order changes.
 */
AbstractQuickPanel {
    id: root
    property bool editMode: false
    Layout.fillWidth: true

    // Sizes
    readonly property real spacing: 8
    readonly property real padding: 0
    readonly property real baseCellWidth: (width - padding * 2 - spacing * (columns - 1)) / columns
    readonly property real baseCellHeight: 56
    readonly property real nameHeight: 18 // Under the tiles that are not in use
    readonly property real headerHeight: 40 // The line and the hint between the two groups
    implicitHeight: (editMode ? plan.height : plan.usedHeight) + padding * 2
    Behavior on implicitHeight { SSpring { response: 0.35; epsilon: 0.5 } }
    property real editProgress: editMode ? 1 : 0
    Behavior on editProgress { NumberAnimation { duration: Theme.duration(160) } }
    onEditModeChanged: if (!editMode) cancel()

    // Tiles
    readonly property list<string> availableToggleTypes: ["network", "bluetooth", "idleInhibitor", "easyEffects", "nightLight", "darkMode", "cloudflareWarp", "gameMode", "screenSnip", "colorPicker", "onScreenKeyboard", "mic", "audio", "notifications", "powerProfile", "musicRecognition", "antiFlashbang", "github"]
    readonly property int columns: Math.max(1, Config.options.sidebar.quickToggles.android.columns)
    readonly property var saved: { // [{ type, size }]
        const list = Config.ready ? Config.options.sidebar.quickToggles.android.toggles : [], seen = [], result = [];
        for (const tile of list) {
            if (!tile || !availableToggleTypes.includes(tile.type) || seen.includes(tile.type)) continue;
            seen.push(tile.type);
            result.push({ type: tile.type, size: Math.max(1, Math.min(2, columns, tile.size)) });
        }
        return result;
    }
    property var draft: null
    property string held: "" // Type of the tile that is dragged or resized
    property int heldSize: 1
    property bool dragging: false
    readonly property var arranged: draft ?? saved
    readonly property var plan: arrange(arranged)

    function arrange(list: var): var { // Where every tile goes: { tiles: { type: { used, index, size, x, y, width } }, usedHeight, height }
        const tiles = {}, stepX = baseCellWidth + spacing, stepY = baseCellHeight + spacing;
        let column = 0, row = 0;
        list.forEach((tile, index) => {
            if (column + tile.size > columns) {
                column = 0;
                row++;
            }
            tiles[tile.type] = { used: true, index: index, size: tile.size, x: column * stepX, y: row * stepY, width: stepX * tile.size - spacing };
            column += tile.size;
        });
        const usedHeight = (row + 1) * stepY - spacing, top = usedHeight + headerHeight;
        const spare = availableToggleTypes.filter(type => !tiles[type]);
        spare.forEach((type, index) => {
            tiles[type] = { used: false, index: index, size: 1, x: index % columns * stepX, y: top + Math.floor(index / columns) * (stepY + nameHeight), width: baseCellWidth };
        });
        return { tiles: tiles, usedHeight: usedHeight, height: top + Math.max(1, Math.ceil(spare.length / columns)) * (stepY + nameHeight) - spacing };
    }

    // Changes
    function save(list: var): void {
        const text = JSON.stringify(list);
        if (text !== JSON.stringify(root.saved)) Config.options.sidebar.quickToggles.android.toggles = JSON.parse(text);
    }
    function add(type: string): void {
        if (!plan.tiles[type].used) save([...arranged, { type: type, size: 1 }]);
    }
    function remove(type: string): void {
        save(arranged.filter(tile => tile.type !== type));
    }
    function resize(type: string, size: int): void {
        save(resized(type, size));
    }
    function resized(type: string, size: int): var {
        return arranged.map(tile => tile.type === type ? { type: type, size: Math.max(1, Math.min(2, columns, size)) } : tile);
    }
    function moveBy(type: string, offset: int): void {
        const from = plan.tiles[type].index, to = from + offset, list = [...arranged];
        if (!plan.tiles[type].used || to < 0 || to >= list.length) return;
        list.splice(to, 0, list.splice(from, 1)[0]);
        save(list);
    }

    function focusNext(type: string, offset: int): void { // Arrows go over the tiles in their order
        const tiles = Array.from(tileArea.children);
        for (let i = plan.tiles[type].index + offset; i >= 0 && i < arranged.length; i += offset) {
            const next = tiles.find(item => item.type === arranged[i].type);
            if (next?.enabled) return next.forceActiveFocus(Qt.TabFocusReason); // One that is not available would lose the focus
        }
    }
    function hold(type: string, drag: bool): void {
        heldSize = plan.tiles[type].size;
        draft = [...saved];
        held = type;
        dragging = drag;
    }
    function dragTo(center: point): void { // The held tile goes where its place would be nearest to it
        const rest = draft.filter(tile => tile.type !== held), now = draft.findIndex(tile => tile.type === held);
        if (center.y > plan.usedHeight + headerHeight / 2) {
            if (now >= 0) draft = rest;
            return;
        }
        let best = null;
        for (let i = 0; i <= rest.length; i++) {
            const list = [...rest.slice(0, i), { type: held, size: heldSize }, ...rest.slice(i)], place = arrange(list).tiles[held];
            const distance = Math.hypot(place.x + place.width / 2 - center.x, place.y + baseCellHeight / 2 - center.y) - (i === now ? 12 : 0); // No flicker halfway
            if (!best || distance < best.distance) best = { index: i, list: list, distance: distance };
        }
        if (best.index !== now) draft = best.list;
    }
    function drop(): void {
        const list = draft;
        held = "";
        dragging = false;
        if (list) save(list);
        draft = null;
    }
    function cancel(): void {
        held = "";
        dragging = false;
        draft = null;
    }

    Item {
        id: tileArea
        anchors.fill: parent
        anchors.margins: root.padding

        Column { // Between the tiles in use and the others
            visible: opacity > 0
            opacity: root.editProgress
            width: parent.width
            y: root.plan.usedHeight + 10
            spacing: 6
            Rectangle {
                width: parent.width
                height: 1
                color: Theme.separator
            }
            SText {
                width: parent.width
                elide: Text.ElideRight
                style: "subheadline"
                level: "secondary"
                text: root.dragging ? (root.plan.tiles[root.held]?.used ? Translation.tr("Drag a tile below the line to remove it") : Translation.tr("Drag a tile above the line to add it"))
                    : Translation.tr("Drag a tile to add, move or remove it")
            }
        }

        Rectangle { // Where the dragged tile will land
            readonly property var place: root.plan.tiles[root.held] ?? null
            visible: root.dragging && place !== null
            x: place?.x ?? 0
            y: place?.y ?? 0
            width: place?.width ?? 0
            height: root.baseCellHeight
            radius: height / 2
            color: Theme.fill2
            border.width: 1
            border.color: Theme.separator
        }

        Repeater { // The model never changes: a tile is loaded once it is needed and stays the same object while it moves
            model: root.availableToggleTypes
            Loader {
                id: loader
                required property string modelData
                readonly property bool needed: root.editProgress > 0 || root.saved.some(tile => tile.type === modelData)
                readonly property string file: modelData === "notifications" ? "AndroidNotificationToggle" : modelData === "musicRecognition" ? "AndroidMusicRecognition" : modelData === "github" ? "AndroidGitHubToggle"
                    : `Android${modelData[0].toUpperCase()}${modelData.slice(1)}Toggle`
                readonly property var menus: ({
                    antiFlashbang: "nightLight", nightLight: "nightLight", audio: "audioOutput", mic: "audioInput",
                    bluetooth: "bluetooth", network: "wifi", github: "github"
                })
                function update(): void {
                    if (needed) setSource(`androidStyle/${file}.qml`, { panel: root, type: modelData });
                    else source = "";
                }
                onNeededChanged: update()
                Component.onCompleted: update()
                onLoaded: {
                    item.parent = tileArea; // Next to the other tiles: their stacking and the press effect depend on it
                    const name = menus[modelData];
                    if (name) item.openMenu.connect(() => root.openDialog(name));
                }
            }
        }
    }
    readonly property Item canvas: tileArea
}
