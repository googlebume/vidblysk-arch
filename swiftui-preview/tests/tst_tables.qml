import QtQuick
import QtTest
import "../kit"

TestCase {
    id: test
    name: "Tables"; when: windowShown; width: 700; height: 760; visible: true
    readonly property var data0: [{ id: "1", name: "Б", kind: "x", size: 3 }, { id: "2", name: "А", kind: "y", size: 3 }, { id: "3", name: "В", kind: "x", size: 10 }, { id: "4", name: "Г", kind: "y", size: 1 }]
    readonly property var tree: [{ id: "a", title: "A", children: [{ id: "b", title: "B", children: [{ id: "c", title: "C" }] }, { id: "d", title: "D" }] }, { id: "z", title: "Z" }]
    STable {
        id: t; width: 420; height: 200; selectionMode: "multiple"
        columns: [{ id: "name", title: "Name", width: 150, editable: true, hideable: false }, { id: "kind", title: "Kind", width: 100 }, { id: "size", title: "Size", width: 120, editable: true, minWidth: 60 }, { id: "extra", title: "Extra", width: 200, text: r => "e" + r.id }]
    }
    SDisclosureGroup { id: g; y: 210; width: 200; label: "Group"; SText { text: "Inside" } SDisclosureGroup { id: inner; label: "Nested"; SText { text: "Deep" } } }
    SColumnBrowser { id: b; y: 330; width: 420; height: 150; items: test.tree }
    SPathControl { id: p; y: 490; width: 260; bordered: true; path: ["Диск", "Документи", "Робота", "Проєкти", "План"].map((n, i) => ({ id: String(i), title: n })) }
    SPathControl { id: pop; x: 300; y: 490; width: 160; pathStyle: "popUp"; path: p.path }
    SCollectionGrid { id: grid; y: 530; width: 420; height: 220; items: Array.from({ length: 14 }, (_, i) => ({ id: "g" + i, title: "Item " + i, disabled: i === 5 })) }
    SOutlineGroup { id: outline; x: 450; width: 220; items: test.tree }
    SignalSpy { id: hits; target: p; signalName: "activated" }
    SignalSpy { id: popHits; target: pop; signalName: "activated" }

    function init() { Theme.windowActive = true; t.enabled = true; t.sortOrder = []; t.customization = { order: [], hidden: {}, widths: {} }; t.cellColumn = ""; t.rows = data0; t.selection = []; t.flick.contentX = 0; hits.clear(); popHits.clear(); mouseMove(test, 690, 750); wait(400); }
    function shown() { const r = []; for (let i = 0; i < t.count; i++) r.push(t.list.entryAt(i).key); return r.join(""); }
    function hx(id) { return t.places[id] + t.widthOf(id) / 2 - t.flick.contentX; }
    function cell(i, id, mods) { mouseMove(t, hx(id), 26 + i * 24 + 10); mouseClick(t, hx(id), 26 + i * 24 + 10, Qt.LeftButton, mods ?? Qt.NoModifier); }

    function test_sort() {
        mouseClick(t, hx("name"), 10); compare(shown(), "2134"); mouseClick(t, hx("name"), 10); compare(shown(), "4312");
        mouseClick(t, hx("size"), 10); compare(shown(), "4123"); compare(t.sortOrder.length, 1);
        mouseClick(t, hx("name"), 10, Qt.LeftButton, Qt.ShiftModifier); compare(t.sortOrder.length, 2); compare(shown(), "4213");
        mouseClick(t, hx("name"), 10, Qt.LeftButton, Qt.ShiftModifier); compare(shown(), "4123");
    }
    function test_sortDragOutCancels() { mousePress(t, hx("kind"), 10); mouseMove(t, hx("kind"), 80); mouseRelease(t, hx("kind"), 80); compare(t.sortOrder.length, 0); }
    function test_resize() {
        const x = t.places.kind; mousePress(t, x, 10); mouseMove(t, x + 20, 10); mouseMove(t, x + 40, 10); mouseRelease(t, x + 40, 10); compare(t.widthOf("name"), 190); compare(t.sortOrder.length, 0);
        const y = t.places.extra; mousePress(t, y, 10); mouseMove(t, y - 50, 10); mouseMove(t, y - 200, 10); mouseRelease(t, y - 200, 10); compare(t.widthOf("size"), 60);
        mouseDoubleClickSequence(t, t.places.kind, 10); verify(t.widthOf("name") < 80); compare(t.sortOrder.length, 0);
    }
    function test_reorder() {
        const x = hx("name"); mousePress(t, x, 10); mouseMove(t, x + 10, 10); mouseMove(t, x + 80, 10); mouseMove(t, x + 110, 10); wait(120); mouseRelease(t, x + 110, 10);
        compare(t.visibleOrder.slice(0, 2), ["kind", "name"]); compare(t.sortOrder.length, 0); compare(t.dragged, null);
        wait(500); mouseClick(t, hx("name"), 10); compare(t.sortOrder.length, 1);
    }
    function test_headerKeyboard() {
        const h = t.headers.itemAt(1); h.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Space); compare(t.sortOrder[0].column, "kind");
        keyClick(Qt.Key_Right, Qt.AltModifier); compare(t.widthOf("kind"), 110); keyClick(Qt.Key_Left, Qt.ControlModifier); compare(t.visibleOrder[0], "kind");
    }
    function test_menuHides() {
        mouseClick(t, hx("kind"), 10, Qt.RightButton); wait(400); keyClick(Qt.Key_Escape); wait(300);
        t.setColumnHidden("kind", true); compare(t.visibleOrder, ["name", "size", "extra"]); verify(t.headerItems("name").length > 5);
        for (const c of ["name", "size", "extra"]) t.setColumnHidden(c, true); compare(t.visibleOrder.length, 1);
    }
    function test_selectAndCells() {
        cell(0, "name"); compare(t.selection, ["1"]); cell(2, "kind", Qt.ShiftModifier); compare(t.selection, ["1", "2", "3"]);
        cell(0, "kind"); keyClick(Qt.Key_Right); compare(t.cellColumn, "name"); keyClick(Qt.Key_Right); keyClick(Qt.Key_Right); keyClick(Qt.Key_Right); compare(t.cellColumn, "extra"); verify(t.flick.contentX > 0);
        keyClick(Qt.Key_Down); compare(t.cellColumn, "extra"); compare(t.selection, ["2"]);
        keyClick(Qt.Key_Escape); compare(t.cellColumn, ""); keyClick(Qt.Key_Delete); compare(t.count, 4);
    }
    function test_edit() {
        cell(0, "name"); keyClick(Qt.Key_F2); verify(t.editing); wait(30); keyClick("q"); keyClick(Qt.Key_Tab); compare(t.rows[0].name, "q"); wait(30); compare(t.editing.column, "size");
        keyClick("w"); keyClick(Qt.Key_Return); verify(t.editing); // Not a number
        keyClick(Qt.Key_A, Qt.ControlModifier); keyClick("7"); keyClick(Qt.Key_Return); verify(!t.editing); compare(t.rows[0].size, 7);
        wait(30); verify(t.list.focused);
        mouseMove(t, hx("name"), 60); mouseDoubleClickSequence(t, hx("name"), 60); verify(t.editing); wait(30); keyClick(Qt.Key_Escape); compare(t.rows[1].name, "А");
    }
    function test_disabled() { t.enabled = false; mouseClick(t, hx("name"), 10); cell(0, "name"); compare(t.sortOrder.length, 0); compare(t.selection, []); }
    function test_disclosure() {
        g.isExpanded = false; wait(500); const h = g.header; mouseClick(h); verify(g.isExpanded); wait(80); verify(g.height > 30 && g.height < g.implicitHeight + 1); wait(500);
        h.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Left); verify(!g.isExpanded); keyClick(Qt.Key_Right, Qt.AltModifier); verify(g.isExpanded && inner.isExpanded);
        mousePress(h); mouseMove(h, 20, 90); mouseRelease(h, 20, 90); verify(g.isExpanded);
        wait(500); mouseClick(h, 20, 10, Qt.LeftButton, Qt.AltModifier); verify(!g.isExpanded && !inner.isExpanded); wait(400);
        g.enabled = false; mouseClick(h); verify(!g.isExpanded); g.enabled = true;
    }
    function test_outlineGrows() { outline.expanded = []; wait(600); const h = outline.height; outline.forceActiveFocus(); keyClick(Qt.Key_Down); keyClick(Qt.Key_Right, Qt.AltModifier); compare(outline.count, 5); tryCompare(outline, "height", h + 3 * 28); }
    function test_browser() {
        b.selectionPath = []; wait(50); mouseClick(b, 40, 12); compare(b.selectionPath, ["a"]); wait(50); keyClick(Qt.Key_Right); compare(b.selectionPath, ["a", "b"]);
        wait(50); keyClick(Qt.Key_Right); compare(b.selectionPath, ["a", "b", "c"]); wait(50); keyClick(Qt.Key_Left); compare(b.selectionPath, ["a", "b"]); wait(50);
        keyClick(Qt.Key_Down); compare(b.selectionPath, ["a", "d"]); keyClick(Qt.Key_Left); wait(50); keyClick(Qt.Key_Down); compare(b.selectionPath, ["z"]); wait(500);
        mousePress(b, 180, 60); mouseMove(b, 200, 60); mouseMove(b, 230, 60); mouseRelease(b, 230, 60); verify(Math.abs(b.widthOf(0) - 230) < 3); compare(b.widthOf(1), 180);
        mouseDoubleClickSequence(b, b.widthOf(0), 60); compare(b.widthOf(0), 90);
    }
    function test_path() {
        compare(p.modes[0] > 0, true); compare(p.modes[4], 2); verify(p.modes.slice(1, 4).some(m => m < 2));
        mouseClick(p, 20, 14); compare(hits.signalArguments[0][0], 0);
        p.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_End); keyClick(Qt.Key_Left); wait(300); compare(p.modes[3], 2); keyClick(Qt.Key_Return); compare(hits.signalArguments[1][0], 3);
        p.width = 90; wait(300); p.width = 260;
    }
    function test_pathPopUp() { mouseClick(pop); wait(400); keyClick(Qt.Key_Down); keyClick(Qt.Key_Down); keyClick(Qt.Key_Return); tryCompare(popHits, "count", 1); wait(300); }
    function test_grid() {
        const w = grid.tileWidth, c = grid.columns; verify(c >= 3);
        mouseClick(grid, 12 + w / 2, 60); compare(grid.selection, ["g0"]); keyClick(Qt.Key_Right); compare(grid.selection, ["g1"]); keyClick(Qt.Key_Down); compare(grid.currentKey, "g" + (1 + c === 5 ? 5 + c : 1 + c));
        grid.pick("g4"); keyClick(Qt.Key_Right); compare(grid.selection, ["g6"]); keyClick(Qt.Key_End, Qt.ShiftModifier); compare(grid.selection.length, 8); verify(grid.flick.contentY > 0);
        keyClick(Qt.Key_Home); compare(grid.selection, ["g0"]); keyClick(Qt.Key_A, Qt.ControlModifier); compare(grid.selection.length, 13);
        mousePress(grid, 4, 4); compare(grid.selection, []); mouseMove(grid, 20, 20); mouseMove(grid, 12 + w * 1.5, 80); compare(grid.selection, ["g0", "g1"]); mouseMove(grid, 12 + w * 0.5, 80); compare(grid.selection, ["g0"]);
        keyClick(Qt.Key_Escape); mouseRelease(grid, 30, 80); compare(grid.selection, []);
    }
}
