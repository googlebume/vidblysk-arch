.pragma library
// Places of the desktop widgets on their grid. Only numbers here, checked by box/desktopGrid.test.js.
// A place is { column, row }, counted from 0, in a grid from the middle of the screen (`first` below 0) the columns to the left of it are negative. A size takes whole steps, `gap` px of which stay empty on the right and below.
// Instead of the name of a size there can be a free one, { columns, rows }, in quarters of a step. Then a place in layout() has them too.
// A widget stands on whole steps, or close to a neighbour that ends between them, or in line with it: then its place is in quarters too.

var STEP = 90, GAP = 16;
var PART = 0.25, LEAST = 1;
var SIZES = { small: { columns: 2, rows: 2 }, medium: { columns: 4, rows: 2 }, large: { columns: 4, rows: 4 } };

function spanOf(size) { return typeof size === "string" ? SIZES[size] : size; }
/** A free size goes up to a half of the grid, but not below that of a large widget */
function most(grid) {
    const half = (all, large) => Math.min(all, Math.max(large, all / 2));
    return { columns: half(grid.columns, SIZES.large.columns), rows: half(grid.rows, SIZES.large.rows) };
}
/** A free size within the limits, or null when it is damaged */
function limited(grid, span) {
    const top = most(grid), part = (value, max) => Math.max(LEAST, Math.min(max, Math.round(value / PART) * PART));
    return Number.isFinite(span?.columns) && Number.isFinite(span?.rows) ? { columns: part(span.columns, top.columns), rows: part(span.rows, top.rows) } : null;
}
/** The free size with room at `place` that is nearest to a box in px. `now` holds on a little longer. crowded: a neighbour does not let it be as big */
function spanNear(grid, place, width, height, taken, now) {
    const wanted = limited(grid, { columns: (width + grid.gap) / grid.step, rows: (height + grid.gap) / grid.step });
    wanted.columns = Math.min(wanted.columns, grid.first + grid.columns - place.column);
    wanted.rows = Math.min(wanted.rows, grid.rows - place.row);
    let best = null, least = Infinity;
    for (let columns = LEAST; columns <= wanted.columns; columns += PART) {
        for (let rows = LEAST; rows <= wanted.rows; rows += PART) {
            const same = columns === now?.columns && rows === now?.rows;
            const far = Math.hypot(columns * grid.step - grid.gap - width, rows * grid.step - grid.gap - height) - (same ? 4 : 0);
            if (far < least && isFree(grid, { columns, rows }, place, taken)) {
                best = { columns, rows };
                least = far;
            }
        }
    }
    return best ? Object.assign(best, { crowded: wanted.columns - best.columns > PART || wanted.rows - best.rows > PART }) : null;
}
/** The largest size with a name that goes into a free one */
function nameWithin(span) {
    return ["large", "medium", "small"].find(name => SIZES[name].columns <= span.columns && SIZES[name].rows <= span.rows) ?? "small";
}

/** The grid of a screen. `insets`: { left, top, right, bottom } taken by the menu bar and the Dock. `centred`: column 0 begins at the middle, so a place means the same on screens of any width */
function make(width, height, insets, scale, centred) {
    const step = Math.round(STEP * scale), gap = Math.round(GAP * scale);
    const w = width - insets.left - insets.right, h = height - insets.top - insets.bottom;
    const all = Math.max(0, Math.floor((w - gap) / step)), columns = centred ? all - all % 2 : all, first = centred ? -columns / 2 : 0, rows = Math.max(0, Math.floor((h - gap) / step));
    // What is left over goes to both sides equally, but above the first row there is always one gap
    return { step, gap, first, columns, rows, x: insets.left + Math.round((w - columns * step + gap) / 2) - first * step, y: insets.top + gap };
}
function box(grid, size, place) {
    const s = spanOf(size);
    const x = Math.round(place.column * grid.step), y = Math.round(place.row * grid.step); // Both edges on whole px, so that all gaps are equal
    return { x: grid.x + x, y: grid.y + y, width: Math.round((place.column + s.columns) * grid.step) - x - grid.gap, height: Math.round((place.row + s.rows) * grid.step) - y - grid.gap };
}
/** The point of the screen in steps, for nearest(). Not a place yet: it is between them, may be taken or outside */
function placeAt(grid, x, y) {
    return { column: (x - grid.x) / grid.step, row: (y - grid.y) / grid.step };
}
function block(size, place) { return { column: place.column, row: place.row, columns: spanOf(size).columns, rows: spanOf(size).rows }; }
/** What a rectangle of the screen that is not a widget takes: with a gap all around, like a widget */
function zone(grid, x, y, width, height) {
    const from = value => Math.floor(value / grid.step / PART) * PART, to = value => Math.ceil((value + grid.gap) / grid.step / PART) * PART;
    const column = from(x - grid.x), row = from(y - grid.y);
    return { column, row, columns: to(x + width - grid.x) - column, rows: to(y + height - grid.y) - row };
}
function isPlace(place) { return Number.isInteger(place?.column / PART) && Number.isInteger(place?.row / PART); }

function isFree(grid, size, place, taken) {
    const s = spanOf(size);
    if (!isPlace(place) || place.column < grid.first || place.row < 0 || place.column + s.columns > grid.first + grid.columns || place.row + s.rows > grid.rows) return false;
    return !taken.some(t => place.column < t.column + t.columns && t.column < place.column + s.columns && place.row < t.row + t.rows && t.row < place.row + s.rows);
}
/** Along one side: whole steps, and where the edges of the neighbours are. { at, by }: `by` are the neighbours it is for, null for a whole step */
function lines(length, first, all, taken, from, span) {
    const found = {}, last = first + all - length;
    for (let at = first; at <= last; at++) found[at] = { at, by: null };
    for (const t of taken) {
        for (const at of [t[from] + t[span], t[from] - length, t[from], t[from] + t[span] - length]) {
            if (at < first || at > last || found[at]?.by === null) continue;
            if (!found[at]) found[at] = { at, by: [] };
            found[at].by.push(t);
        }
    }
    return Object.values(found).sort((a, b) => a.at - b.at);
}
function places(grid, size, taken) { // All of them, free or not, by rows
    const s = spanOf(size), columns = lines(s.columns, grid.first, grid.columns, taken, "column", "columns"), result = [];
    const beside = (t, from, span, at, length) => at < t[from] + t[span] + 1 && t[from] < at + length + 1; // Only next to it: far away it would just look crooked
    for (const row of lines(s.rows, 0, grid.rows, taken, "row", "rows")) {
        for (const column of columns) {
            if (row.by && !row.by.some(t => beside(t, "column", "columns", column.at, s.columns))) continue;
            if (column.by && !column.by.some(t => beside(t, "row", "rows", row.at, s.rows))) continue;
            result.push({ column: column.at, row: row.at });
        }
    }
    return result;
}
/** The free place nearest to `wanted`, or the first one from the top left without it. null: no room */
function nearest(grid, size, wanted, taken) {
    const all = places(grid, size, taken).filter(place => isFree(grid, size, place, taken));
    if (!Number.isFinite(wanted?.column) || !Number.isFinite(wanted?.row)) return all.find(place => Number.isInteger(place.column) && Number.isInteger(place.row)) ?? all[0] ?? null;
    const far = place => Math.pow(place.column - wanted.column, 2) + Math.pow(place.row - wanted.row, 2);
    return all.reduce((best, place) => best === null || far(place) < far(best) ? place : best, null);
}
/** The next free place to one side, over the neighbours in the way. null: none */
function next(grid, size, from, dx, dy, taken) {
    const s = spanOf(size), way = dx || dy;
    const ahead = (dx ? lines(s.columns, grid.first, grid.columns, taken, "column", "columns") : lines(s.rows, 0, grid.rows, taken, "row", "rows")).map(line => line.at).filter(at => (at - (dx ? from.column : from.row)) * way > 0);
    if (way < 0) ahead.reverse();
    return ahead.map(at => dx ? { column: at, row: from.row } : { column: from.column, row: at }).find(place => isFree(grid, size, place, taken)) ?? null;
}
/**
 * Where the widgets are shown: { id: place }. Those that fit where they were saved stay there, the others go to the nearest free place.
 * One without any room is missing in the result. A free size gives way: it is cut to its limits and, where it is crowded, gets smaller.
 * `zones`: blocks where no widget may be.
 */
function layout(grid, list, zones) {
    const free = item => typeof item.size !== "string", items = list.map(item => free(item) ? Object.assign({}, item, { size: limited(grid, item.size) }) : item);
    const usual = {}, taken = (zones ?? []).slice(), homeless = [];
    for (const item of items) {
        if (isFree(grid, item.size, item, taken)) settle(item, item, usual, taken);
        else homeless.push(item);
    }
    for (const item of homeless.sort((a, b) => free(a) - free(b))) seat(item, item, usual, taken);
    if (Object.keys(usual).length === items.length) return usual;
    // Small ones may have split the room of a large one: once more in close rows, the large ones first
    const area = item => free(item) ? 0 : SIZES[item.size].columns * SIZES[item.size].rows, dense = {}, full = (zones ?? []).slice();
    for (const item of items.slice().sort((a, b) => area(b) - area(a))) seat(item, null, dense, full);
    return Object.keys(dense).length > Object.keys(usual).length ? dense : usual;

    function seat(item, wanted, places, taken) {
        let size = item.size, place = nearest(grid, size, wanted, taken);
        while (!place && free(item) && Math.max(size.columns, size.rows) > LEAST) { // The longer side first
            size = size.columns >= size.rows ? { columns: Math.max(LEAST, size.columns - PART), rows: size.rows } : { columns: size.columns, rows: Math.max(LEAST, size.rows - PART) };
            place = nearest(grid, size, wanted, taken);
        }
        settle({ id: item.id, size }, place, places, taken);
    }
}
function settle(item, place, places, taken) {
    if (!place) return;
    places[item.id] = Object.assign({ column: place.column, row: place.row }, typeof item.size === "string" ? {} : { columns: item.size.columns, rows: item.size.rows });
    taken.push(block(item.size, place));
}
