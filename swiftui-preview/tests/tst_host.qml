import QtQuick
import QtTest
import "../kit"

/** What a program that uses the kit relies on: closing of what is presented, words, weights, plates over a picture */
TestCase {
    id: t
    name: "Host"; when: windowShown; width: 600; height: 400; visible: true
    property var log: []
    Loader { id: once; anchors.fill: parent; active: false; sourceComponent: SAlert { title: "Hi"; Component.onCompleted: present(); onDismissed: t.log.push("dismissed"); onClosed: { t.log.push("closed"); once.active = false; } } }
    Rectangle { id: photo; width: 300; height: 100; color: "#c03060" }
    SPicker { id: picker; options: ["A", "B"]; selection: "A"; pickerStyle: "segmented"; design: "glass"; backdrop: photo; x: 10; y: 10 }
    SToggle { id: sw; x: 10; y: 60; toggleStyle: "switch"; text: "Wi-Fi" }
    SToggle { id: push; x: 200; y: 60; toggleStyle: "button"; text: "Go" }
    SText { id: bold; y: 200; text: "Bold"; weight: 700 }
    SGlassRim { id: rim; parent: photo }
    STable { id: table; y: 220; width: 300; height: 150; columns: [{ id: "n", title: "N", text: r => r.n, image: r => r.p }]; rows: [{ id: "1", n: "One", p: Qt.resolvedUrl("../../home/none.png") }, { id: "2", n: "Two", p: "" }] }
    function cleanup() { Theme.translate = null; Theme.increaseContrast = false; Theme.glassRim = 1; Theme.fontVariable = true; }

    function test_loaderDropsAnAlertAfterItIsGone() {
        log = [];
        once.active = true;
        verify(once.item !== null && once.item.isPresented);
        wait(700);
        verify(once.item !== null, "It stays while it is presented");
        compare(log, []);
        once.item.dismiss(); once.item.present(); wait(500);
        compare(log, ["dismissed"], "Opened again on the way: not closed");
        once.item.dismiss();
        tryCompare(once, "active", false, 4000);
        compare(log, ["dismissed", "dismissed", "closed"]);
    }
    function test_words() {
        const clear = Qt.createQmlObject('import "../kit"; SHelpLink {}', t, Qt.resolvedUrl("made.qml"));
        compare(clear.label, "Довідка");
        Theme.translate = w => ({ "Довідка": "Help" })[w] ?? w;
        compare(clear.label, "Help");
        clear.destroy();
    }
    function test_boldIsNotThickenedTwice() {
        verify(bold.font.weight <= 600); compare(bold.font.variableAxes.wght, 700);
        Theme.fontVariable = false; compare(bold.font.weight, 700);
    }
    function test_pictureDoesNotShowThroughWithContrast() {
        Theme.increaseContrast = true; wait(300);
        const shot = grabImage(t);
        const c = shot.pixel(10 + picker.width - 14, 10 + 7);
        verify(Math.abs(c.r - c.g) < 0.05 && Math.abs(c.g - c.b) < 0.05, "Gray: " + c);
    }
    function test_toggleButtonOnDemand() {
        compare(sw.button, null); verify(push.button !== null); verify(push.implicitWidth > 20);
        mouseClick(push); compare(push.isOn, true);
    }
    function test_rimFollowsTheTheme() { const was = rim.gleam; Theme.glassRim = 0; compare(rim.gleam, 0); Theme.glassRim = 1; compare(rim.gleam, was); }
    // Wishes of programs
    SButton { id: quiet; x: 320; y: 120; text: "Quiet"; buttonStyle: "accessoryBar"; focusOnPress: false; onTriggered: t.log.push("quiet") }
    SButton { id: glassy; x: 320; y: 160; text: "Glass"; buttonStyle: "glass" }
    SButton { id: own; x: 420; y: 120; iconView: Rectangle { width: 10; height: 10; color: "red" } }
    SWindowButtons { id: lights; x: 320; y: 220; buttons: ["close"]; focusable: true; onClose: t.log.push("close") }
    SGroupBox { id: box; x: 320; y: 260; width: 200; divided: true; footer: "Note"; SText { text: "1" } SText { text: "2" } SText { text: "3" } }
    SAlert { id: ask; title: "Ask"; accessory: Rectangle { height: 30; color: "teal" } actions: [{ text: "Check", keepsOpen: true, action: () => t.log.push("check") }] }
    SSheet { id: sheet; interactiveDismissDisabled: true; onOutsidePressed: t.log.push("outside"); Item { width: 200; height: 80 } }
    SGlassLight { id: light; parent: photo; anchors.fill: parent }

    function test_lightRestsUnderAPointer() { // Qt repeats the hover after every frame
        mouseMove(photo, 280, 90); tryVerify(() => rim.glow === 1 && !rim.moving && light.glow === 1 && !light.moving, 4000);
        for (let i = 0; i < 5; i++) { rim.look(); light.look(); verify(!rim.moving && !light.moving); }
        mouseMove(photo, 200, 90); verify(rim.moving && light.moving, "It goes on after the pointer");
        rim.specular = false; compare(rim.glow, 0); rim.specular = true;
    }
    function test_buttonKeepsTheFocus() {
        log = []; push.forceActiveFocus(); mouseMove(quiet, 5, 5); mouseClick(quiet); compare(log, ["quiet"]); verify(push.activeFocus);
        mouseMove(t, 590, 390); tryVerify(() => quiet.plate.color.a === 0); mouseMove(quiet, 5, 5); tryVerify(() => quiet.plate.color.a > 0.05);
        compare(quiet.glassPlate, null); verify(glassy.glassPlate !== null && glassy.plate === glassy.glassPlate); compare(glassy.plate.parent, glassy); compare(glassy.plate.width, glassy.width);
        glassy.buttonStyle = "bordered"; verify(glassy.plate !== null); wait(20); compare(glassy.glassPlate, null); compare(own.width, own.height);
    }
    function test_colorsOfATheme() { Theme.colors = { label: "#112233", destructive: "#aa0000" }; compare(Theme.label, "#112233"); compare(Theme.label2.b, Theme.label.b); compare(Theme.destructive, "#aa0000"); Theme.colors = {}; compare(Theme.label, "#f5f5f7"); }
    function test_windowButtons() {
        log = []; compare(lights.width, 14); mouseClick(t, 320 - 3, 227); compare(log, ["close"], "Next to it"); mouseClick(t, 320 - 9, 227); compare(log.length, 1);
        lights.children[0].forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Space); compare(log.length, 2);
    }
    function test_windowButtonIsLiquid() {
        const b = lights.children[0], scale = () => b.mapToItem(t, 0, 0, b.width, b.height).width / b.width;
        mousePress(b, 7, 7); tryVerify(() => b.lift > 0.9 && scale() > 1.05);
        mouseMove(b, 40, 7); tryVerify(() => { const r = b.mapToItem(t, 0, 0, b.width, b.height); return r.x + r.width / 2 > 328; }, 2000, "It goes after the pointer");
        log = []; mouseRelease(b, 40, 7); compare(log, [], "Let go outside"); tryVerify(() => b.lift === 0 && scale() === 1 && b.transform.length === 0, 5000);
        Theme.reduceMotion = true; mousePress(b, 7, 7); tryVerify(() => b.lift > 0.9); compare(scale(), 1); mouseRelease(b, 40, 7); tryCompare(b, "lift", 0, 5000); Theme.reduceMotion = false;
    }
    function test_groupBox() { const lines = [], look = i => { if (i.height === 1 && i.visible) lines.push(i.mapToItem(t, 0, 0).y); for (const c of i.children) look(c); }; look(box); compare(lines.length, 2); verify(lines[1] > lines[0]); }
    function test_alertStaysOpen() {
        log = []; ask.present(); wait(500); keyClick(Qt.Key_Return); compare(log, ["check"]); verify(ask.isPresented); ask.dismiss(); tryVerify(() => !ask.visible, 4000);
        sheet.present(); wait(600); log = []; mouseClick(t, 5, 395); compare(log, ["outside"]); verify(sheet.isPresented); sheet.dismiss(); tryVerify(() => !sheet.visible, 4000);
    }
    function test_picturesInATable() {
        const found = [], look = i => { if (i instanceof Image && i.visible && String(i.source).includes("none.png")) found.push(i); for (const c of i.children) look(c); };
        look(table); compare(found.length, 1);
    }
}
