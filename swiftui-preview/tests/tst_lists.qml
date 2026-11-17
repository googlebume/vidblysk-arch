import QtQuick
import QtTest
import "../kit"

TestCase {
    id: test
    name: "Lists"; when: windowShown; width: 460; height: 620; visible: true
    readonly property var fruits: ["Абрикос", "Банан", "Вишня", "Груша", "Диня", "Ківі", "Лимон", "Манго"].map((t, i) => ({ id: "r" + i, title: t }))
    SList { id: l; width: 300; height: 300; listStyle: "plain" }
    Rectangle { id: chip; property string text: "Новий"; x: 330; y: 10; width: 60; height: 24; color: "gray"; Drag.active: chipMouse.drag.active; Drag.hotSpot: Qt.point(10, 12)
        MouseArea { id: chipMouse; anchors.fill: parent; drag.target: chip; drag.threshold: 2; onReleased: chip.Drag.drop() } }
    TextInput { id: other; y: 580; width: 100; height: 20 }
    SignalSpy { id: activated; target: l; signalName: "activated" }
    SignalSpy { id: moved; target: l; signalName: "moved" }
    SignalSpy { id: swiped; target: l; signalName: "swipeAction" }
    SignalSpy { id: refreshed; target: l; signalName: "refresh" }
    SignalSpy { id: more; target: l; signalName: "loadMore" }
    SignalSpy { id: dropped; target: l; signalName: "dropped" }

    function init() {
        Theme.windowActive = true;
        l.animateChanges = false;
        l.listStyle = "plain"; l.selectionMode = "multiple"; l.enabled = true;
        l.canMove = false; l.canDelete = false; l.canRename = false; l.swipeActions = null; l.acceptsDrops = false;
        l.refreshable = false; l.refreshing = false; l.hasMore = false; l.loadingMore = false; l.placeholder = null;
        l.selection = []; l.expanded = []; l.collapsed = [];
        l.sections = [{ id: "a", rows: fruits }];
        l.flick.contentY = 0;
        l.animateChanges = true;
        for (const s of [activated, moved, swiped, refreshed, more, dropped]) s.clear();
        chip.x = 330; chip.y = 10;
        mouseMove(test, 450, 610);
        tryVerify(() => l.flick.y < 0.1); // The refresh spinner of the test before has gone
        wait(20);
    }
    function mid(i) { const e = l.entryAt(i); return e.y + e.h / 2 - l.flick.contentY; }
    function order() { return l.sections.map(s => s.rows.map(r => r.id).join("")).join("|"); }
    function click(i, mods) { mouseClick(l, 60, mid(i), Qt.LeftButton, mods ?? Qt.NoModifier); wait(1); }

    function test_click() { click(2); compare(l.selection, ["r2"]); verify(l.focused); click(4); compare(l.selection, ["r4"]); }
    function test_clickEmptyClears() { click(2); mouseClick(l, 60, 280); compare(l.selection, []); }
    function test_ctrlAndShift() {
        click(1); click(3, Qt.ControlModifier); compare(l.selection, ["r1", "r3"]);
        click(1, Qt.ControlModifier); compare(l.selection, ["r3"]);
        click(2); click(5, Qt.ShiftModifier); compare(l.selection, ["r2", "r3", "r4", "r5"]);
        click(1, Qt.ShiftModifier); compare(l.selection, ["r1", "r2"]);
    }
    function test_single() { l.selectionMode = "single"; click(1); click(3, Qt.ShiftModifier); compare(l.selection, ["r3"]); keyClick(Qt.Key_A, Qt.ControlModifier); compare(l.selection, ["r3"]); }
    function test_selectionNone() { l.selectionMode = "none"; click(1); compare(l.selection, []); keyClick(Qt.Key_Return); compare(activated.count, 1); }
    function test_dragSelects() { mousePress(l, 60, mid(1)); mouseMove(l, 60, mid(2)); mouseMove(l, 60, mid(4)); compare(l.selection, ["r1", "r2", "r3", "r4"]); mouseMove(l, 60, mid(2)); compare(l.selection, ["r1", "r2"]); mouseRelease(l, 60, mid(2)); }
    function test_arrows() {
        click(0); keyClick(Qt.Key_Down); compare(l.selection, ["r1"]); verify(l.byKeyboard);
        keyClick(Qt.Key_Down, Qt.ShiftModifier); keyClick(Qt.Key_Down, Qt.ShiftModifier); compare(l.selection, ["r1", "r2", "r3"]);
        keyClick(Qt.Key_Up, Qt.ShiftModifier); compare(l.selection, ["r1", "r2"]);
        keyClick(Qt.Key_Down, Qt.AltModifier); compare(l.selection, ["r7"]);
        keyClick(Qt.Key_Down); compare(l.selection, ["r7"]);
        keyClick(Qt.Key_Up, Qt.AltModifier); keyClick(Qt.Key_Up); compare(l.selection, ["r0"]);
        keyClick(Qt.Key_A, Qt.ControlModifier); compare(l.selection.length, 8);
    }
    function test_skipsDisabled() { l.rows = null; l.sections = [{ id: "a", rows: fruits.map((f, i) => i === 1 ? Object.assign({ disabled: true }, f) : i === 2 ? Object.assign({ selectionDisabled: true }, f) : f) }]; click(0); keyClick(Qt.Key_Down); compare(l.selection, ["r3"]); click(1); compare(l.selection, ["r3"]); }
    function test_typeSelect() { click(0); l.typeSelect("л"); compare(l.selection, ["r6"]); wait(1100); l.typeSelect("к"); compare(l.selection, ["r5"]);
        l.sections = [{ id: "a", rows: ["Apple", "Bear", "Beet", "Corn"].map(n => ({ id: n, title: n })) }]; wait(1100); keyClick("b"); keyClick("e"); keyClick("e"); compare(l.selection, ["Beet"]); }
    function test_focusDims() { click(1); verify(l.focused); other.forceActiveFocus(); verify(!l.focused); compare(l.selection, ["r1"]); l.forceActiveFocus(); Theme.windowActive = false; verify(!l.focused); }
    function test_disabled() { l.enabled = false; mouseClick(l, 60, mid(1)); compare(l.selection, []); }
    function test_rename() {
        l.canRename = true; click(1); keyClick(Qt.Key_Return); compare(l.editingKey, "r1");
        keyClick("x"); keyClick("y"); keyClick(Qt.Key_Return); compare(l.editingKey, ""); compare(l.sections[0].rows[1].title, "xy");
        tryVerify(() => l.focused);
        keyClick(Qt.Key_F2); keyClick("z"); keyClick(Qt.Key_Escape); compare(l.sections[0].rows[1].title, "xy");
        keyClick(Qt.Key_F2); keyClick(Qt.Key_Backspace); keyClick(Qt.Key_Return); compare(l.editingKey, "r1"); keyClick(Qt.Key_Escape); // Empty is not saved
        mouseDoubleClickSequence(l, 60, mid(3)); compare(l.editingKey, "r3"); wait(20); keyClick("q"); other.forceActiveFocus(); compare(l.sections[0].rows[3].title, "q");
        l.forceActiveFocus(); keyClick(Qt.Key_Z, Qt.ControlModifier); compare(l.sections[0].rows[3].title, "Груша");
    }
    function test_renameWhileTheOldRowLeaves() { // The row is back before its old copy has collapsed: one field, not two
        l.canRename = true; click(1);
        l.sections = [{ id: "a", rows: fruits.filter(f => f.id !== "r1") }]; wait(30);
        l.sections = [{ id: "a", rows: fruits }]; l.selection = ["r1"];
        l.startEdit("r1"); compare(l.editingKey, "r1"); wait(50); compare(l.editingKey, "r1");
        keyClick("x"); keyClick(Qt.Key_Return); compare(l.sections[0].rows[1].title, "x");
    }
    function test_deleteUndoRedo() {
        l.canDelete = true; click(1); click(2, Qt.ShiftModifier); keyClick(Qt.Key_Delete);
        compare(order(), "r0r3r4r5r6r7"); compare(l.selection, ["r3"]);
        wait(60);
        keyClick(Qt.Key_Z, Qt.ControlModifier); compare(order(), "r0r1r2r3r4r5r6r7");
        keyClick(Qt.Key_Z, Qt.ControlModifier | Qt.ShiftModifier); compare(order(), "r0r3r4r5r6r7");
        wait(900); compare(l.count, 6);
    }
    function test_moveByDrag() {
        l.canMove = true;
        const y = mid(1); mousePress(l, 60, y); mouseMove(l, 60, y + 8); verify(l.dragging);
        mouseMove(l, 60, y + 30); mouseMove(l, 60, y + 52); wait(200);
        mouseRelease(l, 60, y + 52); compare(order(), "r0r2r3r1r4r5r6r7"); compare(moved.count, 1);
        wait(1000); compare(Object.keys(l.hiddenMap).length, 0);
        l.undo(); compare(order(), "r0r1r2r3r4r5r6r7");
    }
    function test_moveGroupAndCancel() {
        l.canMove = true; click(1); click(3, Qt.ControlModifier);
        let y = mid(3); mousePress(l, 60, y); mouseMove(l, 60, y - 8); mouseMove(l, 60, -20); compare(l.contentHeight, 8 * 24); wait(150); mouseRelease(l, 60, -20);
        compare(order(), "r1r3r0r2r4r5r6r7"); compare(l.selection, ["r1", "r3"]); wait(700);
        y = mid(2); mousePress(l, 60, y); mouseMove(l, 60, y + 10); mouseMove(l, 60, y + 80); keyClick(Qt.Key_Escape); verify(!l.dragging); mouseRelease(l, 60, y + 80);
        compare(order(), "r1r3r0r2r4r5r6r7"); compare(moved.count, 1);
    }
    function test_moveToSectionAndKeyboard() {
        l.canMove = true; l.sections = [{ id: "a", header: "A", rows: fruits.slice(0, 3) }, { id: "b", header: "B", rows: [] }];
        wait(700);
        const y = mid(0); mousePress(l, 60, y); mouseMove(l, 60, y + 10); mouseMove(l, 60, y + 150); mouseRelease(l, 60, y + 150);
        compare(order(), "r1r2|r0"); compare(moved.signalArguments[0][1], "b");
        wait(700); click(0); keyClick(Qt.Key_Down, Qt.AltModifier | Qt.ShiftModifier); compare(order(), "r2r1|r0");
    }
    function swipe(i, to) { const y = mid(i); mousePress(l, 200, y); const step = Math.sign(to) * 12; for (let x = step; Math.abs(x) < Math.abs(to); x += step) mouseMove(l, 200 + x, y, 8); mouseMove(l, 200 + to, y, 150); mouseRelease(l, 200 + to, y); }
    function test_swipe() {
        l.canDelete = true;
        l.swipeActions = () => ({ leading: [{ id: "pin", text: "Pin", icon: "keep", tint: Theme.orange }], trailing: [{ id: "delete", text: "Delete", icon: "delete", role: "destructive" }, { id: "flag", text: "Flag", icon: "flag" }] });
        swipe(2, -90); tryCompare(l, "swipeX", -116);
        mouseClick(l, 300 - 90, mid(2)); compare(swiped.signalArguments[0][1], "flag"); tryCompare(l, "swipedKey", "");
        swipe(2, -20); tryCompare(l, "swipedKey", ""); compare(order().length, 16);
        swipe(3, 90); tryCompare(l, "swipeX", 58); mouseClick(l, 200, mid(6)); tryCompare(l, "swipedKey", ""); // A click elsewhere closes
        compare(l.selection.includes("r6"), false);
        swipe(1, -190); compare(order(), "r0r2r3r4r5r6r7"); compare(swiped.count, 2);
    }
    function test_swipeResists() {
        l.swipeActions = () => ({ trailing: [{ id: "a", text: "A" }], fullSwipe: false });
        const y = mid(1); mousePress(l, 200, y); mouseMove(l, 190, y); mouseMove(l, 20, y); verify(l.swipeX > -58 - 80); verify(l.swipeX < -58); mouseRelease(l, 20, y); tryCompare(l, "swipeX", -58); l.closeSwipe();
        tryCompare(l, "swipedKey", "");
    }
    function test_wheelSwipe() { l.canDelete = true; for (let i = 0; i < 4; i++) mouseWheel(l, 100, mid(2), -40, 0); compare(l.swipedKey, "r2"); tryCompare(l, "swipeX", -58); l.closeSwipe(); tryCompare(l, "swipedKey", ""); }
    function test_outline() {
        l.sections = [{ id: "", rows: [{ id: "a", title: "A", children: [{ id: "b", title: "B", children: [{ id: "c", title: "C" }] }] }, { id: "z", title: "Z" }] }];
        wait(20); click(0); keyClick(Qt.Key_Right); compare(l.count, 3); keyClick(Qt.Key_Right); compare(l.selection, ["b"]);
        keyClick(Qt.Key_Left); compare(l.selection, ["a"]); keyClick(Qt.Key_Left); compare(l.count, 2);
        keyClick(Qt.Key_Right, Qt.AltModifier); compare(l.count, 4); keyClick(Qt.Key_Left, Qt.AltModifier); compare(l.expanded.length, 0);
        wait(700); mouseClick(l, 18, mid(0), Qt.LeftButton, Qt.AltModifier); compare(l.count, 4);
        click(2); mouseClick(l, 18, mid(0)); compare(l.selection, ["a"]); // The closed branch takes the selection
    }
    function test_sections() {
        l.sections = [{ id: "a", header: "A", collapsible: true, footer: "Note", rows: fruits }, { id: "b", header: "B", rows: fruits.map(f => ({ id: "x" + f.id, title: f.title })) }];
        wait(700); mouseClick(l, 40, 10); compare(l.collapsed, ["a"]); compare(l.count, 8); wait(100); wait(600);
        mouseClick(l, 40, 10); compare(l.count, 16); wait(700);
        l.flick.contentY = 100; wait(50);
        l.selection = []; mouseClick(l, 200, 5, Qt.RightButton); compare(l.selection, []); // The stuck header covers the rows
    }
    function test_refreshAndMore() {
        l.refreshable = true; for (let i = 0; i < 8 && !refreshed.count; i++) mouseWheel(l, 60, 60, 0, 120);
        compare(refreshed.count, 1); verify(l.refreshing); wait(400); l.refreshing = false;
        l.forceActiveFocus(); keyClick(Qt.Key_R, Qt.ControlModifier); compare(refreshed.count, 2); l.refreshing = false; wait(300);
        l.hasMore = true; l.askMore(); tryCompare(more, "count", 1); l.askMore(); wait(20); compare(more.count, 1);
    }
    function test_dropBetween() {
        l.acceptsDrops = true; mousePress(chip, 10, 12); mouseMove(chip, 5, 14); mouseMove(chip, -100, 60); mouseMove(chip, 0, 12);
        const p = chip.mapToItem(l, 10, 12); wait(30); mouseRelease(chip, 0, 12);
        compare(dropped.count, 1); const at = dropped.signalArguments[0][1]; verify(at >= 1 && at <= 5); l.insertRow("a", at, { id: "new", title: "Новий" }); compare(l.sections[0].rows[at].id, "new");
    }
    function test_tenThousand() {
        l.animateChanges = false;
        let t = Date.now(); l.sections = [{ id: "a", rows: Array.from({ length: 10000 }, (_, i) => ({ id: "n" + i, title: "Row " + i })) }]; const build = Date.now() - t;
        l.animateChanges = true;
        t = Date.now(); for (let i = 0; i < 100; i++) l.flick.contentY = i * 2300; const scroll = (Date.now() - t) / 100;
        l.forceActiveFocus(); t = Date.now(); keyClick(Qt.Key_A, Qt.ControlModifier); const all = Date.now() - t; compare(l.selection.length, 10000);
        l.pick("n5000"); l.canDelete = true; t = Date.now(); keyClick(Qt.Key_Delete); const del = Date.now() - t; compare(l.count, 9999);
        console.log(`10000 rows: build ${build} ms, scroll step ${scroll} ms, select all ${all} ms, delete ${del} ms`);
        verify(build < 400); verify(scroll < 16); verify(all < 200); verify(del < 200);
        keyClick(Qt.Key_Down, Qt.AltModifier); compare(l.selection, ["n9999"]); compare(l.flick.contentY, l.contentHeight - l.flick.height);
    }
    function test_emptyAndReset() { l.sections = []; click2(); l.forceActiveFocus(); for (const k of [Qt.Key_Down, Qt.Key_Up, Qt.Key_Left, Qt.Key_Return, Qt.Key_Delete, Qt.Key_End]) keyClick(k); compare(l.selection, []); }
    function click2() { mouseClick(l, 60, 60); }
}
