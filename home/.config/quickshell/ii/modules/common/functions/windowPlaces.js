.pragma library
// Which window was on which workspace, and where the windows of an app go after login. Only data here, checked by box/windowPlaces.test.js.
// Windows are clients of `hyprctl clients -j`. A place is what a dispatcher takes as a workspace: "3", "special:minimized", "name:mail".
// The memory: { class: { seen, windows: [{ place, title }] } }

var MOST_APPS = 40;

function keyOf(client) { return String(client?.class || client?.initialClass || "").toLowerCase(); }
function placeOf(client) {
    const id = client?.workspace?.id ?? 0, name = String(client?.workspace?.name ?? "");
    return id > 0 ? String(id) : name.startsWith("special") ? name : name === "" ? "" : `name:${name}`;
}
function byApp(clients) {
    const apps = {};
    for (const client of clients) {
        const key = keyOf(client), place = placeOf(client);
        if (key === "" || place === "" || client.mapped === false) continue;
        (apps[key] = apps[key] ?? []).push({ place, title: String(client.title ?? "") });
    }
    return apps;
}

/**
 * The memory after a look at the open windows. An app without windows keeps its last ones: it may have been closed by the shutdown.
 * For the same reason an app with fewer windows than before changes only when `sure`; until then `waiting` is true.
 * `held`: apps whose windows are still on the way to their places.
 */
function remember(memory, clients, held, sure, now) {
    const open = byApp(clients), next = Object.assign({}, memory);
    let waiting = false;
    for (const key in open) {
        if (held.includes(key)) continue;
        if (!sure && open[key].length < (memory[key]?.windows?.length ?? 0)) { waiting = true; continue; }
        if (JSON.stringify(memory[key]?.windows) !== JSON.stringify(open[key])) next[key] = { seen: now, windows: open[key] };
    }
    const extra = Object.keys(next).filter(key => !open[key]).sort((a, b) => (next[b].seen ?? 0) - (next[a].seen ?? 0)).slice(MOST_APPS);
    for (const key of extra) delete next[key];
    return { memory: next, waiting };
}

/** How much two titles have in common, 0 to 1. The parts between dashes count: "file - project - editor". `common`: parts that all windows have */
function likeness(a, b, common) {
    if (a !== "" && a === b) return 1;
    const parts = title => title.split(/ [-–—] /).map(part => part.replace(/^[●•*]\s*/, "").trim()).filter(part => part !== "" && !common.includes(part));
    const left = parts(a), right = parts(b);
    if (left.length === 0 || right.length === 0) return 0;
    return 0.9 * left.filter(part => right.includes(part)).length / Math.max(left.length, right.length);
}

/** { address: place } for the windows [{ address, title }] of an app, by title first, then in the order they opened. More windows than before stay where they are */
function assign(slots, windows) {
    const name = slots.map(slot => slot.title.split(/ [-–—] /).pop().trim());
    const common = slots.length > 0 && name.every(part => part === name[0]) ? [name[0]] : [];
    const pairs = [];
    windows.forEach((window, w) => slots.forEach((slot, s) => {
        const score = likeness(window.title, slot.title, common);
        if (score > 0) pairs.push({ w, s, score });
    }));
    pairs.sort((a, b) => b.score - a.score || a.w - b.w || a.s - b.s);
    const slotOf = {}, taken = {};
    for (const pair of pairs) {
        if (slotOf[pair.w] !== undefined || taken[pair.s]) continue;
        slotOf[pair.w] = pair.s;
        taken[pair.s] = true;
    }
    const left = slots.map((_, s) => s).filter(s => !taken[s]);
    const places = {};
    windows.forEach((window, w) => {
        const s = slotOf[w] ?? left.shift();
        if (s !== undefined) places[window.address] = slots[s].place;
    });
    return places;
}
