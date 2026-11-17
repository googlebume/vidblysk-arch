import QtQuick
import QtTest
import "../kit"

/** Found by the shell that runs on the kit all day */
TestCase {
    id: t
    name: "Shell"; when: windowShown; width: 700; height: 500; visible: true
    Rectangle { id: back; anchors.fill: parent; color: Theme.windowBg }
    Component { id: pane; Rectangle { width: 60; height: 30; radius: 10; color: Theme.fill; SGlassRim { } } }
    SButton { id: b; x: 200; y: 40; text: "Press"; controlSize: "large" }
    SButton { id: right; x: 600; y: 120; text: "Menu" }
    SMenu { id: menu; items: [{ text: "One", image: Qt.resolvedUrl("none.png"), items: [{ text: "Two", items: [{ text: "Three", items: [{ text: "Four" }] }] }] }, { text: "Last" }] }
    STextField { id: field; x: 20; y: 200; width: 200 }
    Component { id: token; Rectangle { width: 30; height: 14; color: "teal" } }
    SContentUnavailable { id: none; x: 300; y: 200; width: 300; height: 220; title: "None"; SButton { id: a1; text: "A" } SButton { id: a2; text: "B"; visible: false } }
    SFieldPopup { id: pop; parent: field; items: [{ title: "A" }] }
    function cleanup() { menu.close(); pop.close(); Theme.reduceMotion = false; mouseRelease(b); wait(300); }

    function test_neighbourGoneWhilePressed() {
        failOnWarning(/TypeError/);
        const near = pane.createObject(t, { x: b.x + b.width + 4, y: b.y }), left = pane.createObject(t, { x: b.x - 64, y: b.y });
        mouseMove(b, 5, 5); mousePress(b, b.width - 6, b.height / 2); wait(120);
        near.children[0].destroy(); wait(60); left.destroy(); wait(60);
        mouseMove(b, b.width + 20, 10); wait(200); near.destroy(); wait(60); mouseRelease(b, 5, 5); wait(500);
    }
    function test_menuShowsWithoutLiquidGlass() {
        Theme.reduceMotion = true; const made = Qt.createQmlObject('import "../kit"; SMenu { items: [{ text: "A" }] }', t, Qt.resolvedUrl("made.qml"));
        made.open(b, "pointer"); wait(400); const p = made.panelAt(0); verify(p.glass.presence > 0.99, p.glass.presence); verify(p.glass.visible); made.close(); tryVerify(() => made.panelAt(0) === null, 2000, "gone with the glass"); made.destroy();
    }
    function test_keysInMenusToTheLeft() {
        menu.open(right, "keyboard"); wait(400); if (menu.hot[0] < 0) keyClick(Qt.Key_Down); keyClick(Qt.Key_Right); wait(300); compare(menu.hot.length, 2); verify(menu.panelAt(1).frame.left, "No room at the right");
        keyClick(Qt.Key_Left); wait(300); compare(menu.hot.length, 3, "Left goes further"); verify(menu.panelAt(2).frame.left);
        keyClick(Qt.Key_Right); compare(menu.hot.length, 2, "Right goes back");
    }
    function test_pictureInAMenu() { menu.open(b, "pointer"); wait(300); let n = 0; const look = i => { if (i instanceof Image && i.visible && String(i.source).includes("none.png")) n++; for (const c of i.children) look(c); }; look(menu.panelAt(0)); compare(n, 1); }
    function test_leadingComesLater() {
        const was = field.input.mapToItem(field, 0, 0).x, one = token.createObject(null); field.leadingItems.push(one); wait(50);
        verify(one.visible && one.parent !== null); verify(field.input.mapToItem(field, 0, 0).x >= was + 30);
    }
    function test_popupOfAFieldIsSolid() { pop.show(); wait(200); compare(pop.background.opaque, true); }
    function test_hiddenActions() { fuzzyCompare(a1.mapToItem(none, a1.width / 2, 0).x, none.width / 2, 1); a2.visible = true; wait(50); compare(a1.y, a2.y); verify(a2.x > a1.x); a1.visible = a2.visible = false; wait(30); a1.visible = true; wait(50); verify(a1.visible && a1.mapToItem(none, 0, 0).y > 50); }
}
