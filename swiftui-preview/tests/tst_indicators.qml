import QtQuick
import QtTest
import "../kit"

TestCase {
    name: "Indicators"; when: windowShown; width: 600; height: 300; visible: true
    SProgressView { id: bar; x: 20; y: 20; label: "x" }
    SGauge { id: gauge; x: 20; y: 100; from: 10; to: 20; value: 15 }
    SRatingIndicator { id: stars; x: 20; y: 160; onEdited: spy.n++ }
    SLevelIndicator { id: level; x: 20; y: 200; warningValue: 6; criticalValue: 8 }
    SActivityRings { id: rings; x: 300; y: 20; rings: [{ value: 2, color: "#ff0000" }] }
    SLiquidTrackScene { id: scene; x: 300; y: 120; width: 300; height: 170; padding: 0
        SProgressView { id: gbar; x: 10; y: 10; width: 280; design: "glass"; backdrop: scene.picture }
        SProgressView { id: gring; x: 10; y: 40; progressViewStyle: "circular"; design: "glass"; backdrop: scene.picture }
        SGauge { id: ggauge; x: 80; y: 50; width: 200; design: "glass"; backdrop: scene.picture; colors: [Theme.green, Theme.red] }
        SLevelIndicator { id: glevel; x: 10; y: 110; width: 280; design: "glass"; backdrop: scene.picture; warningValue: 6; tiered: true }
    }
    readonly property var glassy: [gbar, gring, ggauge, glevel]
    QtObject { id: spy; property int n }
    function init() { bar.value = null; bar.total = 1; bar.interval = null; bar.phase = "running"; stars.value = 2; stars.enabled = stars.editable = true; spy.n = 0; }

    function test_progress() {
        verify(bar.indeterminate); verify(bar.moving);
        bar.value = 50; bar.total = 200; compare(bar.fraction, 0.25); verify(!bar.moving);
        bar.value = 900; compare(bar.fraction, 1); bar.value = -5; compare(bar.fraction, 0); bar.total = 0; compare(bar.fraction, 0);
        bar.phase = "finished"; compare(bar.fraction, 1); bar.value = null; bar.phase = "stalled"; verify(!bar.moving);
    }
    function test_timer() {
        const now = Date.now(); bar.interval = [new Date(now - 5000), new Date(now + 5000)]; wait(50);
        fuzzyCompare(bar.fraction, 0.5, 0.05); compare(bar.valueText, "0:05");
        bar.interval = [new Date(now - 9000), new Date(now - 1000)]; compare(bar.fraction, 0); compare(bar.valueText, "0:00");
    }
    function test_gauge() { compare(gauge.fraction, 0.5); gauge.value = 99; compare(gauge.fraction, 1); gauge.value = 0; compare(gauge.fraction, 0); }
    function test_ratingClick() {
        mouseClick(stars, stars.cell * 3.5, 8); compare(stars.value, 4); mouseClick(stars, stars.cell * 3.5, 8); compare(stars.value, 3); compare(spy.n, 2);
        mousePress(stars, stars.cell * 0.5, 8); mouseMove(stars, stars.cell * 4.5, 8); compare(stars.shown, 5); compare(stars.value, 3);
        mouseMove(stars, stars.cell * 4.5, 90); mouseRelease(stars, stars.cell * 4.5, 90); compare(stars.value, 3);
    }
    function test_ratingKeys() {
        stars.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Right); compare(stars.value, 3); keyClick(Qt.Key_5); compare(stars.value, 5);
        keyClick(Qt.Key_Right); compare(stars.value, 5); keyClick(Qt.Key_0); compare(stars.value, 0); keyClick(Qt.Key_Left); compare(stars.value, 0);
    }
    function test_ratingLocked() { stars.editable = false; mouseClick(stars, stars.cell * 4.5, 8); compare(stars.value, 2); stars.editable = true; stars.enabled = false; mouseClick(stars, stars.cell * 4.5, 8); compare(stars.value, 2); }
    function test_level() {
        level.value = 5; compare(level.level, Theme.success); level.value = 6; compare(level.level, Theme.yellow); level.value = 9; compare(level.level, Theme.red);
        level.value = 5.4; compare(level.filled, 5); level.value = 50; compare(level.filled, 10);
    }

    function test_glassDrop() { // An increase sends a drop, it melts into the fill, then nothing runs
        for (const c of [gbar, gring]) { c.phase = "running"; c.value = 0.2; } ggauge.value = 0.2; glevel.value = 2; wait(50);
        tryVerify(() => glassy.every(c => !c.liquidTrack.active), 4000);
        gbar.value = gring.value = ggauge.value = 0.7; glevel.value = 7;
        verify(glassy.every(c => c.liquidTrack.active && c.liquidTrack.fluid.running)); wait(120);
        const f = gbar.liquidTrack.fluid; verify(f.lead.x > f.front.x); gbar.value = 0.4; // Back in the middle of it
        tryVerify(() => glassy.every(c => !c.liquidTrack.active), 5000); fuzzyCompare(f.front.x, 0.4 * 280, 0.5); fuzzyCompare(glevel.liquidTrack.fluid.front.x, 0.7 * 280, 0.5);
    }
    function test_glassFull() {
        gbar.value = 0.6; wait(100); tryVerify(() => !gbar.liquidTrack.active, 4000); gbar.value = 1; let shone = false;
        tryVerify(() => { shone = shone || gbar.liquidTrack.fluid.glint < 1; return !gbar.liquidTrack.active; }, 5000); verify(shone, "a glint runs over a full one");
    }
    function test_glassChase() { // Without a value it runs, but not while hidden or stalled
        gbar.value = null; gbar.phase = "running"; verify(gbar.liquidTrack.active); wait(100); verify(gbar.liquidTrack.active);
        scene.visible = false; tryVerify(() => !gbar.liquidTrack.active); scene.visible = true; verify(gbar.liquidTrack.active);
        gbar.phase = "stalled"; tryVerify(() => !gbar.liquidTrack.active, 4000);
        Theme.increaseContrast = true; verify(glassy.every(c => !c.liquidTrack)); Theme.increaseContrast = false; verify(glassy.every(c => c.liquidTrack));
    }
}
