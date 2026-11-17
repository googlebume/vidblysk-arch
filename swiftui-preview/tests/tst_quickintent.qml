import QtQuick
import QtTest
import "../kit"

/** A command tile: red only under the press, readable then, opens its commands and is never switched on */
TestCase { id: tc
    name: "QuickIntent"; when: windowShown; width: 440; height: 520; visible: true
    property string got
    Rectangle { id: bg; anchors.fill: parent; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.orange } GradientStop { position: 1; color: Theme.indigo } } }
    SQuickPanel { id: p; x: 20; y: 20; width: 400; height: implicitHeight; backdrop: bg; onPicked: (t, c) => tc.got = c
        tiles: [{ type: "off", name: "Вимкнути", icon: "power_settings_new", status: "Оберіть дію", intent: "destructive", command: true, details: [{ text: "Заблокувати", icon: "lock" }, { text: "Перезавантажити", icon: "restart_alt", intent: "change" }, { text: "Вимкнути", icon: "power_settings_new", intent: "destructive" }] }, { type: "cast", name: "Трансляція", icon: "cast" }]
        layout: [{ type: "off", size: 2 }, { type: "cast", size: 2 }] }
    function ratio(a, b) { const x = Theme.luminance(a), y = Theme.luminance(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); }
    function test_command() { for (const d of [true, false]) { Theme.dark = d; wait(500); const o = p.tileOf("off"), at = o.mapToItem(tc, 0, 0);
        mousePress(o, 90, 28); wait(300); const g = grabImage(tc); let worst = 99; for (let x = 60; x < 150; x += 6) for (const y of [8, 48]) worst = Math.min(worst, ratio(g.pixel(at.x + x, at.y + y), Theme.label));
        console.log("contrast", d, worst.toFixed(2)); verify(worst >= 4.5, worst.toFixed(2)); mouseRelease(o); wait(1500); verify(!p.isOn("off")); compare(p.openType, "off");
        const rows = []; const walk = i => { if (i.detail) rows.push(i); for (const c of i.children) walk(c); }; walk(o); mousePress(rows[2]); wait(250); mouseRelease(rows[2]); compare(got, "Вимкнути"); verify(!p.isOn("off")); compare(p.openType, ""); wait(1200); } Theme.dark = true; }

    // Two tiles never lie over each other, at rest or on the way. The one in the hand may
    SQuickPanel { id: grid; x: 20; y: 20; width: 400; height: implicitHeight; visible: false; backdrop: bg
        tiles: ["a", "b", "c", "d", "e", "f"].map(n => ({ type: n, name: n.toUpperCase(), icon: "star", details: /a|b|e/.test(n) ? [{ text: "1" }, { text: "2" }, { text: "3" }] : [] })) }
    function deepest(): real {
        const list = grid.arranged.map(t => grid.tileOf(t.type)).filter(t => t && !t.loose); let worst = 0;
        list.forEach((a, i) => list.slice(i + 1).forEach(b => { worst = Math.max(worst, Math.min(Math.min(a.x + a.width, b.x + b.width) - Math.max(a.x, b.x), Math.min(a.y + a.height, b.y + b.height) - Math.max(a.y, b.y))); }));
        return worst;
    }
    function watch(name: string, still = false): void { // still: nothing has to move
        let worst = 0, frames = 0; const start = Date.now();
        do { wait(4); worst = Math.max(worst, deepest()); frames++; } while ((grid.flowing || Date.now() - start < 60) && Date.now() - start < 6000);
        verify(!grid.flowing, name + ": comes to rest"); verify(still || frames > 5, name + ": seen moving"); verify(worst <= 2, `${name}: ${worst.toFixed(1)} px`);
        for (const t of grid.arranged) { const i = grid.tileOf(t.type), q = grid.plan.tiles[t.type]; verify(Math.abs(i.x - q.x) < 1 && Math.abs(i.y - q.y) < 1 && Math.abs(i.width - q.w) < 1 && Math.abs(i.height - q.h) < 1 && i.opacity === 1, name + ": " + t.type + " is in its place"); }
    }
    function test_tilesDoNotOverlap() {
        p.visible = false; grid.visible = true; Theme.slow = 2;
        grid.layout = [["a", 2], ["b", 2], ["c", 1], ["d", 1], ["e", 2], ["f", 1]].map(t => ({ type: t[0], size: t[1] })); wait(400); watch("start", true);
        for (const t of ["a", "b", "e"]) { grid.toggleDetails(t); watch("open " + t); grid.toggleDetails(t); watch("close " + t); }
        grid.toggleDetails("a"); wait(120); grid.toggleDetails("a"); wait(80); grid.toggleDetails("b"); watch("turned around"); grid.toggleDetails("e"); watch("from one to another"); grid.toggleDetails("e"); watch("closed");
        grid.editing = true; watch("editing", true);
        for (const t of ["a", "c", "d"]) { grid.edit(t); watch("size " + t); }
        grid.moveBy("a", 1); watch("order"); grid.moveBy("e", -2); watch("order back"); grid.remove("b"); watch("removed"); grid.edit("b"); watch("added");
        const c = grid.tileOf("c"), at = c.mapToItem(tc, c.width / 2, c.height / 2); let worst = 0;
        mousePress(tc, at.x, at.y); for (let i = 1; i <= 20; i++) { mouseMove(tc, at.x - i * 6, at.y - i * 3, 12); worst = Math.max(worst, deepest()); } mouseRelease(tc, at.x - 120, at.y - 60); verify(worst <= 2, "dragging: " + worst); watch("dropped");
        const a = grid.tileOf("a"), edge = a.mapToItem(tc, a.width - 6, a.height / 2), by = a.wide ? -5 : 5; worst = 0;
        mousePress(tc, edge.x, edge.y); for (let i = 1; i <= 18; i++) { mouseMove(tc, edge.x + i * by, edge.y, 12); worst = Math.max(worst, deepest()); } mouseRelease(tc, edge.x + 18 * by, edge.y); verify(worst <= 2, "pulled edge: " + worst); watch("resized");
        grid.editing = false; Theme.slow = 1; grid.visible = false; p.visible = true;
    }
}
