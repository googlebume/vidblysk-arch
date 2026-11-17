import QtQuick
import QtTest
import "../kit"

TestCase {
    id: tc
    name: "Quick"; when: windowShown; width: 1000; height: 700; visible: true
    property string got: ""
    property string started: ""
    property var order: []
    readonly property var acts: ["A", "B", "C", "D"].map((t, i) => ({ icon: "star", text: t, enabled: i !== 1 }))
    SQuickActions { id: ring; x: 0; y: 400; width: 400; height: 300; contextual: true; items: tc.acts; onChosen: i => tc.got = i.text }
    SQuickActions { id: quick; x: 180; y: 300; items: tc.acts; onChosen: i => tc.got = i.text }
    SQuickActions { id: corner; x: 0; y: 0; items: tc.acts; onChosen: i => tc.got = i.text }
    SQuickActions { id: off; x: 300; y: 20; enabled: false; items: tc.acts }
    SQuickPanel {
        id: panel; x: 420; y: 0; width: 380
        tiles: [{ type: "wifi", name: "Wi-Fi", icon: "wifi", on: true, status: "Home", details: [{ text: "Home" }, { text: "Cafe" }] }, { type: "b", name: "B", icon: "star" }, { type: "c", name: "C", icon: "star" }, { type: "d", name: "D", icon: "star", enabled: false }, { type: "e", name: "E", icon: "star" }]
        tracks: [{ title: "One", artist: "x", length: 100, colors: [Theme.red, Theme.blue] }, { title: "Two", artist: "y", length: 50, colors: [Theme.red, Theme.blue] }]
    }
    SDock {
        id: dock; x: 300; y: 520; width: 700; height: implicitHeight
        onLaunched: id => tc.started = id
        onReordered: list => tc.order = list.map(i => i.id)
    }
    function init() {
        Theme.slow = 1; Theme.reduceMotion = false;
        got = ""; started = ""; order = [];
        panel.editing = false; panel.openType = ""; panel.states = {}; panel.choices = {};
        panel.layout = [{ type: "wifi", size: 2 }, { type: "b", size: 1 }, { type: "c", size: 1 }, { type: "d", size: 2 }];
        dock.items = []; dock.order = [];
        dock.items = [{ id: "a", name: "A", running: true }, { id: "b", name: "B" }, { id: "line", separator: true }, { id: "c", name: "C" }];
        mouseMove(tc, 410, 690);
        wait(300);
    }
    function cleanup() { quick.close(); ring.close(); corner.close(); wait(300); }
    function press(item, p) { const q = item.mapFromItem(null, p.x, p.y); return q; }

    // Quick actions
    function test_clickOpensClickChooses() {
        mouseClick(quick, 26, 26); verify(quick.isOpen);
        const s = quick.slots[2]; mouseClick(tc, s.x, s.y);
        compare(got, "C"); verify(!quick.isOpen);
    }
    function test_slideInOneGesture() {
        mousePress(quick, 26, 26); verify(quick.isOpen);
        const s = press(quick, quick.slots[0]); mouseMove(quick, s.x / 2, s.y / 2); mouseMove(quick, s.x, s.y);
        compare(quick.hotIndex, 0);
        mouseRelease(quick, s.x, s.y);
        compare(got, "A"); verify(!quick.isOpen);
    }
    function test_slideToNothingCancels() {
        mousePress(quick, 26, 26); mouseMove(quick, 26, 100); mouseMove(quick, 26, 180); mouseRelease(quick, 26, 180);
        verify(!quick.isOpen); compare(got, "");
    }
    function test_disabledActionIsNotChosen() {
        mouseClick(quick, 26, 26); const s = quick.slots[1]; mouseClick(tc, s.x, s.y); compare(got, "");
    }
    function test_clickOutsideCloses() { mouseClick(quick, 26, 26); mouseClick(tc, 410, 690); verify(!quick.isOpen); compare(got, ""); }
    function test_disabledButton() { mouseClick(off, 26, 26); verify(!off.isOpen); }
    function test_actionsKeyboard() {
        quick.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Space); verify(quick.isOpen); compare(quick.hotIndex, 0);
        keyClick(Qt.Key_Right); compare(quick.hotIndex, 2); // Over the disabled one
        keyClick(Qt.Key_End); compare(quick.hotIndex, 3); keyClick(Qt.Key_Right); compare(quick.hotIndex, 0);
        keyClick(Qt.Key_Escape); verify(!quick.isOpen); compare(got, "");
        keyClick(Qt.Key_Space); keyClick(Qt.Key_End); keyClick(Qt.Key_Return); compare(got, "D");
    }
    function test_cornerStaysInside() {
        corner.open();
        for (const s of corner.slots) verify(s.x >= 24 && s.y >= 24);
        for (let i = 0; i < 4; i++) for (let j = 0; j < i; j++) verify(Math.hypot(corner.slots[i].x - corner.slots[j].x, corner.slots[i].y - corner.slots[j].y) > corner.actionSize);
    }
    function test_context() {
        mouseClick(ring, 180, 150, Qt.RightButton); verify(ring.isOpen);
        const s = ring.slots[3]; mouseClick(tc, s.x, s.y); compare(got, "D");
    }
    function test_reopenWhileClosing() { quick.open(); wait(100); quick.close(); wait(40); quick.open(); wait(700); verify(quick.isOpen); quick.close(); wait(900); verify(!quick.taken); }

    // Panel
    function test_toggleClick() { mouseClick(panel.tileOf("b"), 20, 20); verify(panel.isOn("b")); mouseClick(panel.tileOf("b"), 20, 20); verify(!panel.isOn("b")); }
    function test_toggleDragOut() { const t = panel.tileOf("b"); mousePress(t, 20, 20); mouseMove(t, 20, 200); mouseRelease(t, 20, 200); verify(!panel.isOn("b")); }
    function test_toggleDisabled() { mouseClick(panel.tileOf("d"), 20, 20); verify(!panel.isOn("d")); }
    function test_longPressOpensDetails() {
        const t = panel.tileOf("wifi"); mousePress(t, 60, 28); wait(520); mouseRelease(t, 60, 28);
        compare(panel.openType, "wifi"); verify(panel.isOn("wifi"));
        wait(700); compare(Math.round(t.width), Math.round(panel.canvas.width)); verify(t.height > 100);
        mouseClick(t, 100, 56 + 32 + 16); compare(panel.choiceOf("wifi"), "Cafe");
    }
    function test_arrowOpensDetails() { const t = panel.tileOf("wifi"); mouseClick(t, t.width - 14, 28); compare(panel.openType, "wifi"); verify(panel.isOn("wifi")); }
    function test_toggleKeyboard() {
        const t = panel.tileOf("wifi"); t.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Space); verify(!panel.isOn("wifi")); keyClick(Qt.Key_Down); compare(panel.openType, "wifi"); wait(50);
        keyClick(Qt.Key_Down); keyClick(Qt.Key_Down); keyClick(Qt.Key_Space); compare(panel.choiceOf("wifi"), "Cafe"); verify(panel.isOn("wifi"));
        keyClick(Qt.Key_Escape); compare(panel.openType, ""); verify(t.activeFocus);
        keyClick(Qt.Key_Right); verify(panel.tileOf("b").activeFocus);
    }
    function names() { return panel.layout.map(t => t.type + t.size).join(" "); }
    function test_editDrag() {
        panel.editing = true; wait(600);
        const t = panel.tileOf("c"), to = panel.canvas.mapToItem(t, 20, 28);
        mousePress(t, 44, 28); mouseMove(t, 30, 28); mouseMove(t, to.x, to.y); wait(100);
        const q = panel.canvas.mapToItem(t, 20, 28); mouseMove(t, q.x, q.y); wait(100); mouseRelease(t, q.x, q.y);
        compare(names(), "c1 wifi2 b1 d2");
        wait(900); compare(Math.round(t.x), 0);
    }
    function test_editDragOut() {
        panel.editing = true; wait(600);
        const t = panel.tileOf("b"); mousePress(t, 44, 28); mouseMove(t, 44, 40); mouseMove(t, 44, 250); wait(100); const q = panel.canvas.mapToItem(t, 200, 220); mouseMove(t, q.x, q.y); wait(80); mouseRelease(t, q.x, q.y);
        compare(names(), "wifi2 c1 d2");
    }
    function test_editClickAndGrip() {
        panel.editing = true; wait(600);
        mouseClick(panel.tileOf("e"), 44, 28); compare(names(), "wifi2 b1 c1 d2 e1"); wait(600);
        let t = panel.tileOf("b"); mousePress(t, t.width - 6, 28); mouseMove(t, t.width + 20, 28); mouseMove(t, t.width + 60, 28); mouseRelease(t, t.width, 28);
        compare(names(), "wifi2 b2 c1 d2 e1");
        mouseClick(panel.tileOf("c"), 4, 4); compare(names(), "wifi2 b2 d2 e1");
    }
    function test_editKeyboard() {
        panel.editing = true; const t = panel.tileOf("b"); t.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Right); compare(names(), "wifi2 c1 b1 d2"); keyClick(Qt.Key_Return); compare(names(), "wifi2 c1 b2 d2");
        keyClick(Qt.Key_Delete); compare(names(), "wifi2 c1 d2"); keyClick(Qt.Key_Return); compare(names(), "wifi2 c1 d2 b1");
        keyClick(Qt.Key_Escape); verify(!panel.editing);
    }
    function test_media() {
        const m = panel.player; m.skip(1); compare(m.index, 1); m.skip(1); compare(m.index, 0); m.playing = true; wait(1200); compare(m.position, 1); m.playing = false; m.position = 99; m.skip(-1); compare(m.position, 0); compare(m.index, 0);
    }

    // Dock
    function middle(id) { const t = dock.tileOf(id); return dock.restLeft + t.goal + t.restWidth / 2; }
    readonly property real low: dock.height - 30
    function test_dockGrowsUnderPointer() {
        const t = dock.tileOf("b"), w = t.width, near = middle("b");
        mouseMove(dock, near, low); wait(700);
        verify(t.width > w * 1.6); compare(dock.hovered, t);
        verify(t.x < near && t.x + t.width > near); // Drawn under the pointer, as it is found
        mouseMove(dock, 5, 5); wait(900); compare(Math.round(t.width), Math.round(w));
    }
    function test_dockLaunch() {
        mouseClick(dock, middle("b"), low); compare(started, "b"); verify(dock.tileOf("b").bouncing);
        dock.items = dock.items.map(i => i.id === "b" ? Object.assign({}, i, { running: true }) : i);
        wait(700); verify(!dock.tileOf("b").bouncing); compare(dock.tileOf("b").lift, 0);
        mouseClick(dock, middle("a"), low); compare(started, "a"); verify(!dock.tileOf("a").bouncing);
    }
    function test_dockPressOutCancels() { mousePress(dock, middle("b"), low); compare(dock.pressed, dock.tileOf("b")); mouseMove(dock, middle("b"), low - 4); mouseMove(dock, middle("b"), low - 150); mouseRelease(dock, middle("b"), low - 150); compare(started, ""); }
    function test_dockSeparatorIsNoButton() { mouseClick(dock, middle("line"), low); compare(started, ""); }
    function test_dockReorder() {
        const x = middle("a"), to = middle("c");
        mousePress(dock, x, low); mouseMove(dock, x + 10, low); mouseMove(dock, to - 10, low); mouseMove(dock, to + 20, low); wait(50); mouseRelease(dock, to + 20, low);
        compare(order.join(" "), "b line c a"); compare(started, "");
        wait(1200); compare(dock.tileOf("a").offX, 0); compare(dock.dropTile, null);
    }
    function test_dockKeyboard() {
        dock.forceActiveFocus(Qt.TabFocusReason); compare(dock.current, dock.tileOf("a"));
        keyClick(Qt.Key_Right); keyClick(Qt.Key_Right); compare(dock.current, dock.tileOf("c")); // Over the separator
        keyClick(Qt.Key_Right); compare(dock.current, dock.tileOf("c")); keyClick(Qt.Key_Return); compare(started, "c");
        keyClick(Qt.Key_Home); keyClick(Qt.Key_Right, Qt.ControlModifier); compare(order.join(" "), "b a line c");
        wait(500); verify(dock.tileOf("a").zoom > 1.5);
    }
    // A pressed or pulled button never leaves the surface it lies on
    function outside(item, glass) { // The furthest point of its outline from the glass, px
        const r = item.radius ?? 0, w = item.width, h = item.height, k = Math.min(r, w / 2, h / 2);
        const at = [[k, 0], [w - k, 0], [k, h], [w - k, h], [0, k], [0, h - k], [w, k], [w, h - k], [w / 2, 0], [w / 2, h], [0, h / 2], [w, h / 2]];
        return Math.max(...at.map(p => { const q = item.mapToItem(glass, p[0], p[1]); return glass.outlineAt(q.x, q.y); }));
    }
    function pullAll(item, plate, glass, ways, gap) {
        for (const way of ways) {
            mousePress(item, item.width / 2, item.height / 2);
            let worst = -1e3; const rest = outside(plate, glass);
            for (let i = 1; i <= 10; i++) { mouseMove(item, item.width / 2 + way[0] * i, item.height / 2 + way[1] * i); wait(12); worst = Math.max(worst, outside(plate, glass)); }
            mouseRelease(item, item.width / 2 + way[0] * 10, item.height / 2 + way[1] * 10);
            for (let i = 0; i < 30; i++) { wait(12); worst = Math.max(worst, outside(plate, glass)); }
            verify(worst < 0.5 - (gap ?? 0), `${item.label}: outside by ${worst} px, pulled to ${way}, resting ${rest}`);
            wait(300);
        }
    }
    readonly property var ways: [[-8, 0], [8, 0], [0, -8], [0, 8], [6, -6]]
    function test_hullPanel() {
        for (const type of ["wifi", "c", "b"]) pullAll(panel.tileOf(type), panel.tileOf(type).plate, panel.sheet, ways, 11.5);
        verify(!panel.sheet.pulled);
    }
    function find(item, test) { if (test(item)) return item; for (const c of item.children) { const f = find(c, test); if (f) return f; } return null; }
    function test_hullCards() {
        const mute = find(panel, i => i.label === ": вимкнути" || (i.label ?? "").startsWith("Яскравість:")), play = find(panel.player, i => i.label === "Грати");
        pullAll(mute, mute.plate, panel.sheet, ways); pullAll(play, play.plate, panel.player, ways);
    }
    function test_hullDock() {
        const d = dock, t = d.tileOf("a"), x = middle("a");
        const out = () => { const i = t.iconBox, y = d.height - d.panelHeight, r = i.width * 0.235; return Math.max(...[[r, 0], [i.width - r, 0], [r, i.height], [i.width - r, i.height], [0, r], [i.width, r]].map(p => d.glass.outlineAt(i.x + p[0] - d.glass.x, y + i.y + p[1] - d.glass.y))); };
        mousePress(d, x, low);
        for (let i = 1; i < 16; i++) { mouseMove(d, x + i * 4, low - i * 8); wait(12); if (d.dragged) verify(out() < 0.5, `out ${out()} at ${i}`); }
        mouseRelease(d, x + 60, low - 120);
        for (let i = 0; i < 50 && d.dropTile; i++) { wait(12); if (d.dropTile) verify(out() < 0.5, `back ${out()}`); }
    }
    function test_calm() {
        Theme.reduceMotion = true;
        mouseMove(dock, middle("b"), low); wait(400); compare(Math.round(dock.tileOf("b").width), Math.round(dock.tileWidth));
        mouseClick(quick, 26, 26); const s = quick.slots[0]; mouseClick(tc, s.x, s.y); compare(got, "A"); wait(400); verify(!quick.taken);
        panel.layout = [{ type: "c", size: 2 }]; wait(20); compare(Math.round(panel.tileOf("c").x), 0);
        Theme.reduceMotion = false;
    }
}
