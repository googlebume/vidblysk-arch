import QtQuick
import QtTest
import "../kit"

/** A handler whose `parent` is null for a moment has no owner, and the garbage collector takes it: the control stops to react */
TestCase {
    id: t
    name: "Handlers"; when: windowShown; width: 400; height: 200; visible: true
    component Sweep: Item { property int now: { gc(); return 1; } Component.onCompleted: gc() } // Collects while the rest is being created
    Component { id: tip; SButton { x: 20; y: 20; text: "One"; property alias tag: tag; Sweep {} SHelpTag { id: tag; text: "Tip"; delay: 100 } Sweep {} } }
    Component { id: plate; Rectangle { x: 20; y: 80; width: 120; height: 60; radius: 12; property alias rim: rim; Sweep {} SGlassRim { id: rim } Sweep {} } }
    function init() { mouseMove(t, 390, 190); wait(50); }
    function test_helpAfterCollection() { const b = tip.createObject(t); gc(); wait(50); gc(); mouseMove(b, 5, 5); tryVerify(() => b.tag.shown, 1500); b.destroy(); }
    function test_rimAfterCollection() { const p = plate.createObject(t); gc(); wait(50); gc(); mouseMove(p, 10, 10); tryVerify(() => p.rim.glow > 0.5, 1500); p.destroy(); }
}
