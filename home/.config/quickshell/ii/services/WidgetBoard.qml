pragma ComponentBehavior: Bound
import qs.kit
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io
import "../modules/common/functions/desktopGrid.js" as Grid

/**
 * A list of widgets and their places on the grid (modules/common/functions/desktopGrid.js). DesktopWidgets.qml is the one of the desktop, LockWidgets.qml that of the lock screen.
 * Everything that changes the list goes through the functions here. Each returns false, or "", when there is nothing to do or no room.
 * The saved place changes only by the user: on another screen or with larger text `placesOn` shows a widget elsewhere, and later back.
 */
Singleton { // The root of a singleton, so it has to be one
    id: root
    required property var saved // In the settings: items, style, transparency, blur, hidden
    required property string target // Its name for `qs ipc call`
    property bool centred: false // One list for all screens: the entries have no `screen`, and their columns are counted from the middle
    property var insetsOf: screen => ({ left: 0, top: 0, right: 0, bottom: 0 }) // What the grid leaves free at the edges of a screen
    property bool readOnly: false // The widgets only show: no buttons, menus and clicks. Outside of the edit mode, there all is as usual
    // Something else on the screen that no widget may cover, in its px: { screen name: { key: rect } }. The saved places do not change by it
    property var zones: ({})
    function occupy(screenName: string, key: string, area: var): void { // null: free again
        const old = zones[screenName] ?? {}, next = Object.assign({}, old);
        if (area && area.width > 0 && area.height > 0) next[key] = Qt.rect(area.x, area.y, area.width, area.height);
        else delete next[key];
        if (JSON.stringify(next) !== JSON.stringify(old)) zones = Object.assign({}, zones, { [screenName]: next });
    }
    // Where a press means something although the widgets take none, in px of the screen: { screen name: [{ x, y, width, height, action, name }] }. Told by WidgetLayer
    property var presses: ({})
    function tellPresses(screenName: string, list: var): void {
        if (JSON.stringify(presses[screenName] ?? []) !== JSON.stringify(list)) presses = Object.assign({}, presses, { [screenName]: list });
    }
    property var press: action => false // Does what such a place means
    property string editedScreen: "" // Set by DesktopEdit.qml: there a widget can only be dragged, its content takes no clicks

    readonly property var types: !readOnly ? WidgetKinds.types : Object.keys(WidgetKinds.types).filter(type => !WidgetKinds.types[type].controls).reduce((all, type) => Object.assign(all, { [type]: WidgetKinds.types[type] }), {})
    readonly property var sizeNames: WidgetKinds.sizeNames
    function optionsOf(type: string): var { return WidgetKinds.optionsOf(type); }
    function valuesOf(entry: var): var {
        const values = WidgetKinds.valuesOf(entry);
        if (readOnly) for (const option of optionsOf(entry?.type ?? "")) if (option.kind === "choice") values[option.key] = option.choices.find(c => c.value === values[option.key])?.instead ?? values[option.key];
        return values;
    }
    /** Those of them that mean something with the present values */
    function optionsFor(entry: var): var {
        const values = valuesOf(entry);
        return optionsOf(entry?.type ?? "").filter(option => !option.when || option.when(values, entry?.size, root))
            .map(option => option.choices?.some(c => c.when || readOnly && c.instead) ? Object.assign({}, option, { choices: option.choices.filter(c => (!c.when || c.when(values, entry.size)) && !(readOnly && c.instead)) }) : option);
    }
    /** The name of its shape, for a kind that has several */
    function variantOf(entry: var): string {
        const kind = types[entry?.type], choice = kind?.options.find(option => option.key === kind.variants);
        return choice?.choices.find(c => c.value === valuesOf(entry)[choice.key])?.name ?? "";
    }
    /** How the background of a widget looks: { style, transparency, blur }. The last two, in %, are the same for all widgets and are not those of the panels */
    function lookOf(entry: var): var {
        // Without backgrounds is for all at once. With more contrast they come back, solid
        const none = saved.style === "none", style = none ? (Theme.increaseContrast ? "material" : "none") : valuesOf(entry).style || saved.style, usual = style === "clear" ? { transparency: 38, blur: 7 } : { transparency: 25, blur: 88 };
        const level = key => saved[key] >= 0 ? Math.min(100, saved[key]) : usual[key];
        return { style, transparency: level("transparency"), blur: level("blur") };
    }

    // What can be shown, by id. Entries that are damaged or of a newer version stay in the file
    function isKnown(entry: var): bool {
        return typeof entry?.id === "string" && entry.id !== "" && (types[entry.type]?.sizes.includes(entry.size) ?? false);
    }
    readonly property var known: {
        const found = {};
        for (const entry of saved.items) if (isKnown(entry) && !found[entry.id]) found[entry.id] = entry;
        return found;
    }
    function on(screenName: string): var {
        return Object.values(known).filter(entry => isOn(entry, screenName));
    }
    function isOn(entry: var, screenName: string): bool { return centred ? Boolean(entry) : entry?.screen === screenName; }

    // ---- Grid

    function gridOf(screen: var): var { return Grid.make(screen.width, screen.height, insetsOf(screen), Theme.textScale, centred); }
    function zonesOn(screen: var): var {
        const grid = gridOf(screen);
        return Object.values(zones[screen.name] ?? {}).map(area => Grid.zone(grid, area.x, area.y, area.width, area.height));
    }
    // A widget of a free size has `span` { columns, rows } beside `size`, which stays the name that goes into it. In the functions here a
    // size is a name or such a span; what is shown is in the place, as it can be smaller than what is saved
    function isFree(entry: var): bool { return types[entry?.type]?.free?.(valuesOf(entry)) ?? false; }
    function extentOf(entry: var): var {
        const span = entry.span;
        return isFree(entry) && Number.isFinite(span?.columns) && Number.isFinite(span?.rows) ? { columns: span.columns, rows: span.rows } : entry.size;
    }
    function shownExtent(entry: var, place: var): var { return place?.columns ? { columns: place.columns, rows: place.rows } : entry.size; }
    /** Its size among sizeNames, or "": one of its own */
    function sizeOf(entry: var): string {
        if (!entry) return "";
        const at = extentOf(entry);
        return typeof at === "string" ? at : Object.keys(Grid.SIZES).find(name => Grid.SIZES[name].columns === at.columns && Grid.SIZES[name].rows === at.rows) ?? "";
    }
    function boxOf(screen: var, size: var, place: var): rect {
        const box = Grid.box(gridOf(screen), size, place);
        return Qt.rect(box.x, box.y, box.width, box.height);
    }
    /** { id: { column, row } }, a widget without any room is missing. One of a free size has columns and rows too */
    function placesOn(screen: var): var {
        return Grid.layout(gridOf(screen), on(screen.name).map(entry => ({ id: entry.id, size: extentOf(entry), column: entry.column, row: entry.row })), zonesOn(screen));
    }
    function takenOn(screen: var, exceptId: string): var {
        const places = placesOn(screen);
        return Object.keys(places).filter(id => id !== exceptId).map(id => Grid.block(shownExtent(known[id], places[id]), places[id])).concat(zonesOn(screen));
    }
    /** Where a widget lands when its corner is let go at this point of the screen. null: no room */
    function landing(screen: var, size: var, x: real, y: real, id: string): var {
        const grid = gridOf(screen);
        return Grid.nearest(grid, size, Grid.placeAt(grid, x, y), takenOn(screen, id));
    }
    /** Of these sizes the one nearest to a box in px. `now` holds on a little longer, so it does not flicker half way */
    function sizeNear(screen: var, sizes: var, width: real, height: real, now: string): string {
        let best = "", least = Infinity;
        for (const size of sizes) {
            const box = boxOf(screen, size, { column: 0, row: 0 }), far = Math.hypot(box.width - width, box.height - height) - (size === now ? 16 : 0);
            if (far < least) { best = size; least = far; }
        }
        return best;
    }
    /** The same for a free size: { columns, rows, crowded } with room where the widget is */
    function spanNear(id: string, width: real, height: real, now: var): var {
        const screen = screenOf(known[id]), place = screen ? placesOn(screen)[id] : null;
        return place ? Grid.spanNear(gridOf(screen), place, width, height, takenOn(screen, id), now) : null;
    }
    /** What a new widget takes: the size, or a span of its own shape */
    function extentFor(type: string, size: string, options: var): var {
        const entry = { type, options }, span = types[type]?.starts?.(valuesOf(entry), size);
        return span && isFree(entry) ? span : size;
    }
    function nameOf(size: var): string { return typeof size === "string" ? size : Grid.nameWithin(size); }
    /** Is there room for another size? The corner stays, and the neighbours do not make way */
    function fits(id: string, size: string): bool {
        const entry = known[id], screen = screenOf(entry);
        return screen !== null && types[entry.type].sizes.includes(size) && Grid.isFree(gridOf(screen), size, placesOn(screen)[id], takenOn(screen, id));
    }
    /** The one its place is counted on */
    function screenOf(entry: var): var {
        const name = centred ? editedScreen : entry?.screen;
        return Quickshell.screens.find(s => s.name === name) ?? (centred && entry ? Quickshell.screens[0] ?? null : null);
    }
    /** For a new widget. null: no room */
    function freePlace(screen: var, size: var): var {
        return Grid.nearest(gridOf(screen), size, null, takenOn(screen, ""));
    }

    // ---- Changes

    function write(items: var): bool { // Always a new list: a change inside of the old one would not be saved
        if (JSON.stringify(items) === JSON.stringify(saved.items)) return false;
        saved.items = items;
        return true;
    }
    function change(id: string, values: var): bool { // values null: away with it
        const items = Array.from(saved.items), at = items.findIndex(entry => isKnown(entry) && entry.id === id);
        if (at < 0) return false;
        const old = JSON.parse(JSON.stringify(items[at])); // The entry itself is a view of its place in the list and shows the next one later
        items.splice(at, 1, ...(values ? [Object.assign({}, old, values)] : []));
        if (!write(items)) return false;
        record(() => put(id, old, at));
        return true;
    }
    function seat(screen: var, at: var): var { return Object.assign(centred ? {} : { screen: screen.name }, { column: at.column, row: at.row }); }
    /** `place` as from landing(), or null for the first free one. Returns the id */
    function add(type: string, size: string, screen: var, place: var, values: var): string {
        if (!types[type]?.sizes.includes(size)) return "";
        const extent = extentFor(type, size, values), at = place ?? freePlace(screen, extent);
        if (!at) return "";
        const used = Array.from(saved.items, entry => entry?.id);
        let id = "";
        for (let i = 1; id === "" || used.includes(id); i++) id = `${type}-${i}`;
        write([...saved.items, Object.assign({ id, type, size }, seat(screen, at), { options: values ?? {} }, spanIn(extent))]);
        record(() => put(id, null, 0));
        return id;
    }
    function remove(id: string): bool {
        return change(id, null);
    }
    /** To the nearest free place. The same place again also counts: it may be shown there only for want of room at the saved one */
    function move(id: string, screen: var, column: real, row: real): bool {
        const entry = known[id];
        if (!entry) return false;
        const from = screenOf(entry), size = shownExtent(entry, from ? placesOn(from)[id] : null);
        const at = Grid.nearest(gridOf(screen), size, { column, row }, takenOn(screen, id));
        return at !== null && change(id, Object.assign(seat(screen, at), spanIn(size)));
    }
    function resize(id: string, size: string): bool {
        if (!fits(id, size)) return false;
        const place = placesOn(screenOf(known[id]))[id];
        return change(id, Object.assign({ size, column: place.column, row: place.row }, isFree(known[id]) ? { span: Object.assign({}, Grid.SIZES[size]) } : {}));
    }
    function spanIn(size: var): var { return typeof size === "string" ? {} : { size: Grid.nameWithin(size), span: { columns: size.columns, rows: size.rows } }; }
    /** A free size, cut to its limits. The corner stays */
    function stretch(id: string, columns: real, rows: real): bool {
        const entry = known[id], screen = screenOf(entry), place = screen && isFree(entry) ? placesOn(screen)[id] : null;
        const span = place ? Grid.limited(gridOf(screen), { columns, rows }) : null;
        return span !== null && Grid.isFree(gridOf(screen), span, place, takenOn(screen, id)) && change(id, Object.assign({ column: place.column, row: place.row }, spanIn(span)));
    }
    /** One step to a side, over the neighbours that are in the way. For the arrow keys */
    function step(id: string, dx: int, dy: int): bool {
        const entry = known[id], screen = screenOf(entry), from = screen ? placesOn(screen)[id] : null;
        if (!from) return false;
        const size = shownExtent(entry, from), to = Grid.next(gridOf(screen), size, from, dx, dy, takenOn(screen, id));
        return to !== null && change(id, Object.assign(to, spanIn(size)));
    }
    /** Only the options in `values`, the others stay */
    function setOptions(id: string, values: var): bool {
        const entry = known[id];
        if (!entry || !Object.keys(values).every(key => optionsOf(entry.type).some(option => option.key === key && WidgetKinds.isValid(option, values[key])))) return false;
        const old = typeof entry.options === "object" && !Array.isArray(entry.options) ? entry.options : {};
        const next = { options: Object.assign({}, old, values) }, moved = settled(entry, Object.assign({}, entry, next));
        if (!moved) return false;
        const kinds = optionsOf(entry.type).filter(option => option.key in values).map(option => option.kind);
        tag = kinds.every(kind => kind === "text" || kind === "number") ? `${id} ${Object.keys(values)}` : ""; // A word is one step, not each of its letters
        const did = change(id, Object.assign(next, moved));
        tag = "";
        return did;
    }

    /** Size and place for a widget that gets a free size by its options, or loses it. null: no room */
    function settled(entry: var, next: var): var {
        const screen = screenOf(entry), place = screen ? placesOn(screen)[entry.id] : null;
        if (!place || isFree(entry) === isFree(next)) return {};
        const grid = gridOf(screen), taken = takenOn(screen, entry.id);
        if (isFree(next)) { // The one it had before, if it goes there again
            const span = Grid.limited(grid, next.span);
            return span && Grid.isFree(grid, span, place, taken) ? Object.assign({ column: place.column, row: place.row }, spanIn(span)) : { span: Object.assign({}, Grid.SIZES[entry.size]) };
        }
        const size = Grid.nameWithin(shownExtent(entry, place)), at = Grid.nearest(grid, size, place, taken); // A narrow one may have to move
        return at ? { size, column: at.column, row: at.row } : null;
    }

    // ---- Undo. A step puts back only its own entry: what another window or a widget has written since then stays

    property var steps: [] // { tag, undo }
    property string tag: ""
    property bool undoing: false
    function record(undo: var): void {
        if (undoing || tag !== "" && steps[steps.length - 1]?.tag === tag) return;
        steps = [...steps.slice(-49), { tag, undo }];
    }
    function endStep(): void { // The next change of the same text is a step of its own
        if (steps.length && steps[steps.length - 1].tag !== "") steps = [...steps.slice(0, -1), { tag: "", undo: steps[steps.length - 1].undo }];
    }
    function undo(): bool {
        while (steps.length) {
            const last = steps[steps.length - 1];
            steps = steps.slice(0, -1);
            undoing = true;
            const did = last.undo();
            undoing = false;
            if (did) return true;
        }
        return false;
    }
    function put(id: string, entry: var, index: int): bool { // null: away with it
        const items = Array.from(saved.items), at = items.findIndex(e => e?.id === id);
        if (at >= 0) items.splice(at, 1, ...(entry ? [entry] : []));
        else if (entry) items.splice(Math.min(index, items.length), 0, entry);
        return write(items);
    }

    IpcHandler {
        target: root.target
        function add(type: string, size: string): string { return root.add(type, size, Quickshell.screens[0], null, null) || "no room or no such widget"; }
        function remove(id: string): bool { return root.remove(id); }
        function move(id: string, column: int, row: int): bool { return root.move(id, Quickshell.screens[0], column, row); }
        function resize(id: string, size: string): bool { return root.resize(id, size); }
        function stretch(id: string, columns: real, rows: real): bool { return root.stretch(id, columns, rows); }
        function set(id: string, key: string, value: string): bool { // As JSON: true, 5, "text"
            try { return root.setOptions(id, { [key]: JSON.parse(value) }); } catch (e) { return false; }
        }
        function press(action: string): bool { return root.press(action); }
        function list(): string { return JSON.stringify(Quickshell.screens.map(s => ({ screen: s.name, places: root.placesOn(s) }))); }
    }
}
