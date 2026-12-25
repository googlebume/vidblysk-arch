import QtQuick
import QtTest
import "../kit"

TestCase {
    id: tc
    name: "Presentation"; when: windowShown; width: 800; height: 600; visible: true
    property string log: ""
    property int below: 0
    property string picked: ""

    Item {
        id: scene; anchors.fill: parent
        Rectangle { anchors.fill: parent; color: Theme.windowBg }
        Flickable {
            id: scroll; anchors.fill: parent; contentHeight: 1400
            SButton { id: opener; x: 40; y: 300; text: "Open"; onTriggered: { tc.below++; if (!pop.isPresented) pop.present(); } }
            SButton { id: other; x: 600; y: 40; text: "Other"; onTriggered: tc.below += 10 }
            SButton { id: h1; x: 40; y: 40; text: "One"; SHelpTag { id: t1; text: "First"; target: h1; delay: 250 } }
            SButton { id: h2; x: 120; y: 40; text: "Two"; SHelpTag { id: t2; text: "Second"; target: h2; delay: 5000 } }
        }
    }
    Column { // In a Column, as on a page: hidden children must still be drawn later
        SSheet { id: sheet; Column { width: sheet.contentWidth; SAlertField { id: name; width: 200 } SButton { id: ok; text: "OK"; onTriggered: sheet.dismiss() } } }
        SSheet { id: second; SButton { text: "In" } }
        SSheet { id: tall; detents: [160, 400]; SText { text: "Tall" } }
        SAlert { id: alert; title: "Delete?"; actions: [{ text: "Keep", action: () => tc.log += "K" }, { text: "Delete", role: "destructive", action: () => tc.log += "D" }, { text: "Cancel", role: "cancel", action: () => tc.log += "C" }] }
        SAlert { id: info; title: "Done"; onTriggered: tc.log += "O" }
        SAlert { id: must; title: "Choose"; actions: [{ text: "A", isDefault: false }, { text: "B", isDefault: false }] }
        SConfirmationDialog { id: confirm; source: opener; title: "Sure?"; choices: [{ text: "Erase", role: "destructive", action: () => tc.log += "E" }] }
        SPopover { id: pop; source: opener; detachable: true; SText { text: "Popover"; width: 160; height: 60 } }
        SFullScreenCover { id: cover; source: opener }
        SPanel { id: panel; title: "Panel"; position: Qt.point(300, 200); SText { text: "Body" } }
        SNotificationBanner { id: banner }
        SFileDialog { id: files; tree: ({ name: "/", kind: "folder", children: [{ name: "a", kind: "folder", children: [{ name: "in.txt", kind: "text" }] }, { name: "b.png", kind: "image" }, { name: "c.txt", kind: "text" }, { name: ".h", kind: "text" }] }); onCompleted: paths => tc.picked = paths.join(); onCancelled: tc.picked = "cancelled" }
    }
    function root() { let p = tc; while (p.parent) p = p.parent; return p; }
    function init() {
        Theme.backdrop = scene; Theme.reduceMotion = false; log = ""; below = 0; picked = ""; scroll.contentY = 0;
        sheet.interactiveDismissDisabled = false; tall.interactiveDismissDisabled = false; tall.selectedDetent = 0; name.text = "";
    }
    function cleanup() { for (const p of [sheet, second, tall, alert, info, must, confirm, pop, cover, panel, files]) p.dismiss(); banner.closeAll(); wait(20); tryVerify(() => ![sheet, second, tall, alert, info, must, confirm, pop, cover, panel, files].some(p => p.visible) && banner.count === 0, 3000); }
    function open(p) { p.present(); tryVerify(() => p.reveal > 0.995, 3000); wait(60); }

    function test_drawnFromColumn() {
        const before = grabImage(root()).pixel(400, 40);
        open(sheet);
        verify(!Qt.colorEqual(grabImage(root()).pixel(400, 14), before), "The sheet is really on the screen");
    }
    SGlassMorph { id: drop; anchors.fill: parent; sourceRect: Qt.rect(20, 500, 80, 30); sourceRadius: 15; panel: Qt.rect(300, 100, 260, 180); backdrop: scene }
    SignalSpy { id: rest; target: drop; signalName: "settled" }
    function test_morph() {
        rest.clear(); drop.shown = true; compare(drop.body.x, 20); wait(110);
        const half = drop.body; verify(half.x > 20 && half.y < 500 && drop.progress < 1); drop.shown = false; // Turned round on the way: no jump
        verify(Math.abs(drop.body.x - half.x) < 1 && Math.abs(drop.body.height - half.height) < 1); wait(40); drop.shown = true;
        tryCompare(rest, "count", 1, 3000); compare(drop.body, drop.panel); compare(drop.progress, 1); compare(drop.running, false);
        drop.shown = false; tryCompare(drop, "active", false, 3000); compare(rest.count, 2);
        Theme.liquid = false; drop.shown = true; wait(100); verify(drop.active); compare(drop.melt, 0); compare(drop.rest, 0); tryVerify(() => !drop.running, 3000); compare(drop.contentOpacity, 1); Theme.liquid = true;
        Theme.reduceMotion = true; drop.shown = false; wait(20); compare(drop.body, drop.panel); tryCompare(drop, "active", false, 1000); drop.shown = true; compare(drop.body, drop.panel); tryVerify(() => !drop.running, 1000); drop.shown = false; tryCompare(drop, "active", false, 1000); Theme.reduceMotion = false;
    }
    function test_bannerSource() { mouseMove(root(), 10, 590); banner.post({ title: "A", source: opener, duration: 0 }); wait(500); tryVerify(() => banner.count === 1); wait(700); banner.closeAll(); tryVerify(() => banner.count === 0, 2000); }
    SAlert { id: one; title: "?"; actions: [{ text: "A", role: "destructive" }, { text: "B", intent: "change" }, { text: "C", role: "cancel" }, { text: "D", isDefault: true }] }
    function test_intent() { // The color of an action goes on to its button
        const buttons = item => Array.from(item.children).reduce((all, c) => all.concat(c.buttonRole !== undefined ? [c] : [], buttons(c)), []), find = (item, text) => buttons(item).find(b => b.text === text);
        one.present(); compare(find(one, "A").intent, "destructive"); compare(find(one, "A").pressColor, Theme.red); compare(find(one, "B").intent, "change"); compare(find(one, "C").intent, ""); compare(find(one, "D").pressColor.a, 0); one.dismiss(); tryVerify(() => !one.visible, 5000);
        banner.post({ title: "A", duration: 0, actions: [{ text: "Del", role: "destructive" }, { text: "Send", intent: "info" }] }); tryVerify(() => find(banner, "Send") !== undefined);
        compare(find(banner, "Del").intent, "destructive"); compare(find(banner, "Send").pressColor, Theme.blue); banner.closeAll(); tryCompare(banner, "count", 0, 5000);
    }
    Loader { id: gallery; anchors.fill: parent; active: false }
    SignalSpy { id: frames; target: gallery.Window.window; signalName: "frameSwapped" }
    function test_idle_data() { return [{ tag: "Presentation" }, { tag: "Glass" }]; }
    function test_idle(row) { // The pages draw nothing while nothing happens, at the top as in the middle
        mouseMove(root(), 10, 590); gallery.source = `../pages/${row.tag}Page.qml`; gallery.active = true; const page = gallery.item; verify(page);
        for (const y of [0, 400]) { page.contentY = y; let drawn = 9; for (let i = 0; i < 10 && drawn > 2; i++) { frames.clear(); wait(1000); drawn = frames.count; } verify(drawn < 3, `${drawn} frames at ${y}`); }
        gallery.active = false;
    }
    function test_sheetFocus() {
        opener.forceActiveFocus(Qt.MouseFocusReason); opener.byKeyboard = false;
        open(sheet);
        for (let i = 0; i < 5; i++) { keyClick(Qt.Key_Tab); let p = tc.Window.window.activeFocusItem; while (p && p !== sheet) p = p.parent; verify(p === sheet, "Tab stays inside"); verify(tc.Window.window.activeFocusItem.activeFocusOnTab, "Tab goes to a control"); }
        keyClick(Qt.Key_Escape);
        verify(!sheet.isPresented); verify(opener.activeFocus); verify(!opener.focusVisible, "No ring after a mouse");
    }
    function test_sheetBlocks() { open(sheet); mouseClick(other); compare(below, 0); verify(sheet.isPresented); }
    function test_sheetUnsaved() {
        let asked = 0; const count = () => asked++; sheet.dismissAttempted.connect(count);
        sheet.interactiveDismissDisabled = true; open(sheet);
        keyClick(Qt.Key_Escape); verify(sheet.isPresented); compare(asked, 1);
        keyClick(Qt.Key_Period, Qt.ControlModifier); compare(asked, 2);
        sheet.dismissAttempted.disconnect(count); sheet.dismiss(); verify(!sheet.isPresented);
    }
    function test_sheetOverSheet() {
        open(sheet); open(second); verify(sheet.covered); verify(second.z > sheet.z);
        keyClick(Qt.Key_Escape); verify(!second.isPresented); verify(sheet.isPresented); verify(!sheet.covered); verify(sheet.activeFocus);
    }
    function test_interrupted() { sheet.present(); wait(80); const half = sheet.reveal; verify(half > 0 && half < 1); sheet.dismiss(); wait(16); verify(sheet.reveal > 0); tryVerify(() => !sheet.visible, 2000); }
    function test_detents() {
        open(tall); tryVerify(() => Math.abs(tall.card.height - 160) < 1, 2000);
        const x = 400, y0 = tall.card.y + 80, r = root(), top0 = tall.card.y;
        mousePress(r, x, y0); for (let i = 1; i <= 10; i++) { mouseMove(r, x, y0 - 15 * i); wait(16); }
        compare(Math.round(tall.card.y), Math.round(top0 - 150)); // One to one, with the offset of the grab
        mouseRelease(r, x, y0 - 150); compare(tall.selectedDetent, 1);
        tryVerify(() => Math.abs(tall.card.height - 400) < 1, 2000);
        const y1 = tall.card.y + 80, top1 = tall.card.y;
        mousePress(r, x, y1); for (let i = 1; i <= 10; i++) { mouseMove(r, x, y1 - 10 * i); wait(16); }
        verify(top1 - tall.card.y > 20 && top1 - tall.card.y < 80, "Resists past the highest one"); wait(120); mouseRelease(r, x, y1 - 100);
        tryVerify(() => Math.abs(tall.card.height - 400) < 1, 2000);
        const y2 = tall.card.y + 80; // A short fast flick closes, though the sheet is still nearer to the first detent
        mousePress(r, x, y2); for (let i = 1; i <= 6; i++) { mouseMove(r, x, y2 + 30 * i); wait(8); } mouseRelease(r, x, y2 + 180);
        verify(!tall.isPresented); tryVerify(() => !tall.visible, 2000);
    }
    function test_detentLocked() {
        tall.interactiveDismissDisabled = true; open(tall); tryVerify(() => Math.abs(tall.card.height - 160) < 1, 2000);
        const r = root(), y = tall.card.y + 60; mousePress(r, 400, y); for (let i = 1; i <= 6; i++) { mouseMove(r, 400, y + 25 * i); wait(8); } mouseRelease(r, 400, y + 150);
        verify(tall.isPresented); tryVerify(() => Math.abs(tall.card.y - (600 - 8 - 160)) < 1, 2000);
    }
    function test_alertKeys() {
        open(alert); keyClick(Qt.Key_Return); compare(log, "K");
        open(alert); keyClick(Qt.Key_Escape); compare(log, "KC");
        compare(alert.ordered.map(b => b.text), ["Keep", "Delete", "Cancel"]);
        open(info); keyClick(Qt.Key_Escape); compare(log, "KCO");
        open(must); keyClick(Qt.Key_Escape); keyClick(Qt.Key_Return); verify(must.isPresented, "Nothing to press by default");
    }
    function test_confirmation() { open(confirm); compare(confirm.buttons.length, 2); keyClick(Qt.Key_Return); verify(confirm.isPresented, "A destructive one is never the default"); mouseClick(root(), 5, 5); verify(!confirm.isPresented); compare(log, ""); }
    function test_popoverPlaces() {
        for (const e of ["top", "bottom", "trailing"]) { pop.arrowEdge = e; open(pop); compare(pop.usedEdge, e); pop.dismiss(); tryVerify(() => !pop.visible); }
        pop.arrowEdge = "leading"; open(pop); verify(pop.usedEdge !== "leading", "No room on the left"); verify(pop.card.x >= 8);
        pop.dismiss(); tryVerify(() => !pop.visible);
        pop.arrowEdge = "bottom"; open(pop); const y = pop.card.y; scroll.contentY = 60; wait(60); compare(Math.round(pop.card.y), Math.round(y - 60)); // Follows
    }
    function test_glassIsLight() { // The backdrop was black when the glass appeared later than its shader
        Theme.dark = false; pop.arrowEdge = "bottom"; open(pop); wait(100);
        const c = grabImage(root()).pixel(pop.card.x + pop.card.width - 20, pop.card.y + pop.card.height - 12); Theme.dark = true;
        verify(c.r > 0.85 && c.g > 0.85, `${c}`);
    }
    function test_popoverOutside() {
        pop.arrowEdge = "bottom"; mouseClick(opener); compare(below, 1); tryVerify(() => pop.reveal > 0.99);
        mouseClick(opener); verify(!pop.isPresented, "The source closes it and does not open it again"); compare(below, 1);
        open(pop); mouseClick(other); verify(!pop.isPresented); compare(below, 11); // One click for both
        open(pop); keyClick(Qt.Key_Escape); verify(!pop.isPresented);
    }
    function test_popoverDetach() {
        pop.arrowEdge = "bottom"; open(pop);
        const r = root(), x = pop.card.x + 60, y = pop.card.y + 40;
        mousePress(r, x, y); for (let i = 1; i <= 12; i++) { mouseMove(r, x + 15 * i, y - 10 * i); wait(16); } wait(150); mouseRelease(r, x + 180, y - 120);
        verify(pop.detached); wait(500); mouseClick(other); verify(pop.isPresented, "It is a panel now"); compare(below, 10);
        pop.dismiss();
    }
    SignalSpy { id: answers; target: files; signalName: "completed" }
    function test_filesAnswerOnce() { answers.clear(); open(files); files.finish(["/c.txt"]); tryVerify(() => !files.visible, 3000); wait(100); compare(answers.count, 1); compare(picked, "/c.txt"); }
    function test_help() {
        mouseMove(h1, 5, 5); wait(80); verify(!t1.shown, "Waits"); tryVerify(() => t1.shown, 1500);
        mouseMove(h2, 5, 5); tryVerify(() => t2.shown, 300, "At once after the neighbour"); verify(!t1.shown);
        mousePress(h2); verify(!t2.shown); mouseRelease(h2);
        mouseMove(other, 5, 5);
    }
    function test_cover() { open(cover); tryVerify(() => cover.card.width === 800 && cover.card.height === 600, 2000); keyClick(Qt.Key_Escape); verify(!cover.isPresented); }
    function test_panelClose() { // Its close button is liquid like the ones of a window, and pulled it does not take the panel along
        const find = item => { for (const c of Array.from(item.children)) { if (c.plate && c.width === 14) return c; const inner = find(c); if (inner) return inner; } return null; };
        open(panel); const button = find(panel.card), x = panel.card.x, r = root(); verify(button);
        const at = button.mapToItem(r, 7, 7); mousePress(r, at.x, at.y); wait(150);
        verify(button.lift > 0.5, "Swells and lights up"); compare(button.plate.color, Theme.red);
        for (let i = 1; i <= 5; i++) { mouseMove(r, at.x + 6 * i, at.y); wait(16); }
        wait(150); verify(button.mapToItem(r, 0, 0, 14, 14).width > 15, "Stretches after the pointer"); compare(panel.card.x, x);
        mouseRelease(r, at.x + 30, at.y); wait(50); verify(panel.isPresented, "Let go outside: nothing");
        tryVerify(() => button.lift === 0, 3000); mouseClick(r, at.x, at.y); tryVerify(() => !panel.isPresented, 1000);
    }
    function test_panel() {
        opener.forceActiveFocus(); open(panel); verify(opener.activeFocus, "Does not take the focus"); mouseClick(other); compare(below, 10);
        const r = root(), x = panel.card.x + 120, y = panel.card.y + 12, was = panel.card.x;
        mousePress(r, x, y); for (let i = 1; i <= 5; i++) { mouseMove(r, x - 10 * i, y); wait(16); } compare(Math.round(panel.card.x), was - 50);
        for (let i = 1; i <= 5; i++) { mouseMove(r, x - 50 - 80 * i, y); wait(8); } mouseRelease(r, x - 450, y); wait(900); compare(Math.round(panel.card.x), 8); // Stops at the edge
    }
    function test_banner() {
        mouseMove(root(), 10, 590);
        banner.post({ title: "A", duration: 300 }); banner.post({ title: "B", duration: 0, actions: [{ text: "Go", action: () => tc.log += "G" }] }); compare(banner.count, 2);
        tryVerify(() => banner.count === 1, 3000);
        banner.post({ title: "C", duration: 700 }); wait(400); const r = root(); mouseMove(r, 700, 40); verify(banner.spread); wait(1200); compare(banner.count, 2); // Hover holds the time
        mousePress(r, 600, 40); for (let i = 1; i <= 6; i++) { mouseMove(r, 600 + 25 * i, 40); wait(8); } mouseRelease(r, 750, 40); // Swipe
        tryVerify(() => banner.count === 1, 2000);
    }
    function test_files() {
        files.mode = "importer"; files.allowedContentTypes = ["text"]; open(files);
        compare(files.entries.map(e => e.name), ["a", "b.png", "c.txt"]); verify(!files.canConfirm);
        keyClick(Qt.Key_Down); compare(files.selection, ["a"]); keyClick(Qt.Key_Down); compare(files.selection, ["c.txt"]); // b.png is not allowed
        keyClick(Qt.Key_Up); keyClick(Qt.Key_Down, Qt.ControlModifier); compare(files.directory, "/a"); keyClick(Qt.Key_Up, Qt.ControlModifier); compare(files.directory, "/");
        keyClick(Qt.Key_C); compare(files.selection, ["c.txt"]); keyClick(Qt.Key_Return); compare(picked, "/c.txt"); verify(!files.isPresented);
        tryVerify(() => !files.visible); open(files); keyClick(Qt.Key_Escape); compare(picked, "cancelled");
        tryVerify(() => !files.visible); files.mode = "exporter"; files.defaultFilename = "c.txt"; open(files); keyClick(Qt.Key_Return); verify(files.isPresented); verify(files.covered, "Asks before it replaces");
        keyClick(Qt.Key_Escape); verify(files.isPresented); verify(!files.covered); compare(picked, "cancelled");
    }
    function test_reduceMotion() { Theme.reduceMotion = true; sheet.present(); wait(16); compare(Math.round(sheet.card.y), 12); tryVerify(() => sheet.reveal > 0.99, 500); Theme.reduceMotion = false; }
}
