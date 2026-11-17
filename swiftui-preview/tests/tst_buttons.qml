import QtQuick
import QtTest
import "../kit"

TestCase {
    name: "Buttons"; when: windowShown; width: 300; height: 200; visible: true
    SButton { id: b; x: 50; y: 50; text: "Go"; onTriggered: spy.n++ }
    QtObject { id: spy; property int n: 0 }
    function init() { spy.n = 0; b.enabled = true; b.working = false; }
    function test_click() { mousePress(b); verify(b.down); mouseRelease(b); verify(!b.down); compare(spy.n, 1); }
    function test_dragOutCancels() { mousePress(b); mouseMove(b, 200, 100); verify(!b.down); mouseRelease(b, 200, 100); compare(spy.n, 0); }
    function test_keyboard() { b.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Space); compare(spy.n, 1); verify(b.focusVisible); }
    function test_disabled() { b.enabled = false; mouseClick(b); compare(spy.n, 0); }
    function test_working() { b.working = true; mouseClick(b); compare(spy.n, 0); }
}
