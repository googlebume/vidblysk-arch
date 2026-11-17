import QtQuick
import QtTest
import "../kit"

/** Endless animations stand still while nobody can see them */
TestCase {
    id: t
    name: "Seen"; when: windowShown; width: 300; height: 200; visible: true
    property int frames: 0
    Connections { target: t.Window.window; function onFrameSwapped(): void { t.frames++; } }
    Flickable { id: f; width: 300; height: 200; clip: true; contentHeight: 900
        SSpinner { id: spin; x: 20; y: 20 }
        SFieldRedacted { id: red; x: 20; y: 60; width: 200; height: 60; isRedacted: true; SText { text: "Some words here"; width: 200 } } }
    function drawn(ms) { wait(400); const from = frames; wait(ms); return frames - from; }
    function init() { f.contentY = 0; spin.running = true; red.isRedacted = true; wait(400); }
    function test_spinner() { red.isRedacted = false; wait(300); verify(drawn(500) >= 3, "Turns"); f.contentY = 400; compare(drawn(500), 0); f.contentY = 0; verify(drawn(500) >= 3, "Turns again"); }
    function test_shimmer() { spin.running = false; verify(drawn(500) >= 10, "Runs"); f.contentY = 400; compare(drawn(500), 0); f.contentY = 0; verify(drawn(500) >= 10, "Runs again"); }
}
