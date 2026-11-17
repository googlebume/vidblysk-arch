import QtQuick
import QtTest
import "../kit"

/** A pulled button never leaves the surface it shares: small buttons in fields, tabs and steppers. The others are in tst_glass.qml */
TestCase {
    id: tc
    name: "Hulls"; when: windowShown; width: 640; height: 300; visible: true
    Rectangle { id: back; anchors.fill: parent; color: Theme.windowBg }
    SToolbar { id: bar; x: 10; y: 10; width: 620; title: "T"; backdrop: back; SToolbarItem { itemId: "find"; text: "Find"; placement: "search"; searchText: "abc" } }
    SSearchField { id: search; x: 20; y: 80; width: 200; text: "abc" }
    STextField { id: round; x: 250; y: 80; width: 200; text: "abc"; borderShape: "capsule"; submitButton: true; submitLabel: "send" }
    STextField { id: square; x: 250; y: 130; width: 200; text: "abc"; clearButton: true }
    SDatePicker { id: date; x: 20; y: 130; displayedComponents: "both" }
    STabStrip { id: strip; x: 20; y: 200; width: 420; model: ListModel { ListElement { title: "A"; icon: ""; edited: false } ListElement { title: "B"; icon: ""; edited: false } ListElement { title: "C"; icon: ""; edited: false } } }
    function every(item, test) { if (test(item)) return [item]; let all = []; for (const c of item.children) all = all.concat(every(c, test)); return all; }
    function init() { Theme.reduceMotion = false; back.forceActiveFocus(); wait(400); }
    function outside(b, outline) { // How far the plate with its round corners sticks out, px
        const p = b.plate, w = p.width, h = p.height, k = [p.topLeftRadius, p.topRightRadius, p.bottomRightRadius, p.bottomLeftRadius].map(r => Math.min(r, w / 2, h / 2) * 0.2929);
        return Math.max(...[[w / 2, 0], [w / 2, h], [0, h / 2], [w, h / 2], [k[0], k[0]], [w - k[1], k[1]], [w - k[2], h - k[2]], [k[3], h - k[3]]].map(([x, y]) => { const at = p.mapToItem(outline, x, y); return outline.outlineAt(at.x, at.y); }));
    }
    function pull(b, outline, note) {
        verify(b.hull, note); let out = 0;
        for (const [dx, dy] of [[60, 0], [-60, 0], [0, 60], [0, -60], [300, -200], [-300, 200]]) {
            const look = () => { const d = outside(b, outline); verify(d < 0.3, `${note} ${dx},${dy}: ${d} px outside`); for (const g of outline.bulges) if (g) out = Math.max(out, g.out); };
            mousePress(b, b.width / 2, b.height / 2);
            for (let s = 1; s <= 6; s++) { mouseMove(b, b.width / 2 + dx * s / 6, b.height / 2 + dy * s / 6); wait(16); look(); }
            for (let s = 0; s < 8; s++) { wait(16); look(); }
            mouseRelease(b, b.width / 2 + dx, b.height / 2 + dy);
            for (let s = 0; s < 14; s++) { wait(16); look(); }
            tryVerify(() => !outline.pulled, 2500, note + ": rests");
        }
        verify(out > 0.5, note + ": the outline goes along: " + out);
    }
    function test_toolbarSearch() { const b = every(bar, c => c instanceof SControl && c.visible && c.label === "Очистити пошук")[0]; b.parent.start(); pull(b, b.hull, "toolbar"); }
    function test_searchField() { search.forceActiveFocus(); wait(200); const b = every(search, c => c instanceof SFieldButton && c.visible)[0]; pull(b, b.hull, "search"); }
    function test_capsule() { const b = every(round, c => c instanceof SFieldButton && c.visible)[0]; pull(b, b.hull, "capsule"); }
    function test_wideFieldStops() { // It gives way inside, the field stands still
        const b = every(square, c => c instanceof SFieldButton && c.visible)[0]; compare(b.hull, null); mousePress(b); mouseMove(b, 60, 0); wait(250);
        const at = b.plate.mapToItem(square, b.plate.width, 0); verify(at.x <= square.width, at.x); mouseRelease(b, 60, 0);
    }
    function test_stepper() { const all = every(date, c => c instanceof SControl && (c.label === "Більше" || c.label === "Менше")); compare(all.length, 2); for (const b of all) pull(b, b.hull, b.label); }
    function test_tabs() {
        const all = every(strip, c => c instanceof SControl && c.label.indexOf("Закрити") === 0); compare(all.length, 3);
        for (const i of [0, 1, 2]) { strip.current = i; tryVerify(() => all[i].hull.bed.visible); wait(400); pull(all[i], all[i].hull.bed, "tab " + i); tryVerify(() => !all[i].hull.kept[0] && !all[i].hull.kept[1]); }
        compare(strip.count, 3);
    }
}
