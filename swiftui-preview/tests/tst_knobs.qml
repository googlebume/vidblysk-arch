import QtQuick
import QtTest
import "../kit"

TestCase { // The lens of a knob: open while the knob flies, closed as it comes in
    id: t
    name: "Knobs"; when: windowShown; width: 500; height: 260; visible: true
    Rectangle { anchors.fill: parent; color: Theme.groupedBg }
    SSlider { id: slider; x: 20; y: 30; width: 300; text: "Гучність"; labelsHidden: true }
    SToggle { id: sw; x: 20; y: 100; toggleStyle: "switch" }
    Component { id: late; SSlider { y: 160; width: 300 } }
    SControl { // A tile with a picture of controls on it
        id: tile; x: 380; y: 140; width: 100; height: 100
        Item { id: picture; property bool isPicture: true; anchors.fill: parent; enabled: false; SButton { anchors.centerIn: parent; text: "A" } }
    }
    property var log: []
    FrameAnimation { id: film; property Item knob; property real start; onTriggered: t.log.push({ at: Date.now() - start, x: knob.targetX, glass: knob.glass }) }
    function shoot(knob, action, time) { // What the knob does in every frame
        log = []; film.knob = knob; film.start = Date.now(); film.running = true; action(); wait(time ?? 900); film.running = false;
        const end = log[log.length - 1].x, near = log.findIndex((f, i) => log.slice(i).every(g => Math.abs(g.x - end) < 0.5));
        return { peak: Math.max(...log.map(f => f.glass)), arrived: log[near].at, closed: (log.slice(near).find(f => f.glass < 0.05) ?? { at: 1e4 }).at, full: log.slice(near).filter(f => f.glass > 0.9).length };
    }
    function rest() { tryVerify(() => !slider.thumb.lifted && !sw.thumb.lifted && !slider.liquidTrack && !sw.liquidTrack, 5000, "the liquid is gone at rest"); wait(80); }
    function init() { Theme.reduceMotion = false; slider.visible = true; slider.width = 300; slider.to = 1; slider.value = 0.2; wait(350); rest(); }
    function cleanupTestCase() { Theme.reduceMotion = false; }

    function test_changedElsewhere() { // BR-2
        const f = shoot(slider.thumb, () => slider.value = 0.8);
        verify(f.peak > 0.8, "opens " + f.peak); verify(f.closed - f.arrived < 120, `closes ${f.closed} ${f.arrived}`);
        rest(); compare(slider.thumb.glass, 0);
    }
    function test_picturedControls() { // Disabled only because they are a picture: the tile can be pressed
        const plate = () => Array.from(Window.window.contentItem.children).find(c => c.isForbiddenPlate);
        picture.isPicture = false; mouseMove(tile, 48, 50); mouseMove(tile, 50, 50); tryVerify(() => plate()?.visible === true);
        picture.isPicture = true; mouseMove(tile, 52, 50); tryVerify(() => plate().visible === false);
        tile.enabled = false; mouseMove(tile, 50, 50); tryVerify(() => plate().visible === true); tile.enabled = true;
    }
    function test_steered() { // Volume keys: many steps, each too short for a flight, are one movement
        slider.steered = true;
        const f = shoot(slider.thumb, () => { wait(200); for (let i = 0; i < 25; i++) { slider.value += 0.008; wait(28); } }, 100), open = log.findIndex(g => g.glass > 0.8);
        verify(open > 0, "opens " + f.peak); verify(log.slice(open).every(g => g.glass > 0.75), "stays open"); verify(!slider.editing);
        slider.steered = false; rest(); compare(slider.thumb.glass, 0);
    }
    function test_steeredStill() { Theme.reduceMotion = true; slider.steered = true; const f = shoot(slider.thumb, () => slider.value = 0.6, 300); slider.steered = false; compare(f.peak, 0); }
    function test_clickOnTrack() { // Let go long before the knob is there
        const f = shoot(slider.thumb, () => mouseClick(slider, 260, slider.height / 2));
        verify(f.peak > 0.8, "opens " + f.peak); verify(slider.value > 0.8); rest();
    }
    function test_toggleDoesNotWait_data() { return [{ tag: "short", hold: 0 }, { tag: "usual", hold: 90 }, { tag: "long", hold: 400 }]; }
    function test_toggleDoesNotWait(d) { // BR-3
        const was = sw.isOn, x = sw.width - 20, y = sw.height / 2, f = shoot(sw.thumb, () => { mousePress(sw, x, y); if (d.hold) wait(d.hold); mouseRelease(sw, x, y); }, 900 + d.hold);
        compare(sw.isOn, !was); verify(f.peak > 0.85, "seen " + f.peak);
        verify(f.full <= 2, `stands open for ${f.full} frames`); verify(f.closed - f.arrived < 160, `closes ${f.closed} ${f.arrived}`); rest();
    }
    function test_notAFlight_data() { return ["size", "range of layout", "hidden", "reduceMotion", "rounded"].map(tag => ({ tag })); }
    function test_notAFlight(d) {
        const f = shoot(slider.thumb, () => {
            if (d.tag === "size") slider.width = 220;
            else if (d.tag === "range of layout") for (let i = 0; i < 8; i++) { slider.width = 300 - i * 10; wait(16); }
            else if (d.tag === "hidden") { slider.visible = false; slider.value = 0.9; wait(50); slider.visible = true; }
            else if (d.tag === "reduceMotion") { Theme.reduceMotion = true; slider.value = 0.9; }
            else slider.value = 0.205;
        }, 400);
        verify(f.peak < 0.01, "stays closed " + f.peak);
    }
    function test_firstValue() { // The model answers a moment after the slider is there
        const s = late.createObject(t, { value: 0 });
        const f = shoot(s.thumb, () => { s.value = 0.4; wait(60); s.value = 0.9; }, 500);
        verify(f.peak < 0.01, "" + f.peak); s.destroy();
    }
    function test_playback() { // Many small changes
        slider.value = 0.3; wait(300); rest();
        const f = shoot(slider.thumb, () => { for (let i = 0; i < 40; i++) { slider.value += 0.003; wait(25); } }, 100);
        verify(f.peak < 0.01, "" + f.peak);
    }
    function test_ownDragOpensOnce() {
        const y = slider.height / 2, x = slider.thumb.place + slider.thumb.span / 2;
        mousePress(slider, x, y); for (let i = 1; i <= 12; i++) mouseMove(slider, x + i * 10, y, 16); wait(150); verify(slider.thumb.glass > 0.9);
        const f = shoot(slider.thumb, () => { mouseRelease(slider, x + 120, y); const mine = slider.value; for (const v of [Math.round(mine * 100) / 100, mine]) { wait(60); slider.value = v; } }, 700);
        let up = 0; for (let i = 1; i < log.length; i++) if (log[i].glass > 0.1) up = Math.max(up, log[i].glass - log[i - 1].glass);
        verify(up < 0.05, "opens again " + up); rest(); slider.value = Math.round(slider.value * 100) / 100; wait(200); compare(slider.thumb.glass, 0);
    }
    Component { id: spoken; SSlider { width: 300; labelsHidden: true; valueText: v => `${Math.round(v * 100)}%`; SHelpTag { id: help; delay: 50; text: "Help" } readonly property Item help: help } }
    function tagOf(s) { return Array.from(s.children).find(c => c.saying !== undefined && c.knob !== undefined); }
    function test_valueTag_data() { return [{ tag: "in the middle", x: 60, y: 200 }, { tag: "at the edge", x: 0, y: 200 }, { tag: "no room above", x: 60, y: 0 }, { tag: "still", x: 60, y: 200, still: true }]; }
    function test_valueTag(d) { // BR-13
        Theme.reduceMotion = d.still === true;
        const s = spoken.createObject(t, { x: d.x, y: d.y, value: 0.3 }), told = tagOf(s), y = s.height / 2; verify(!told.tag);
        mouseMove(s, 200, y); wait(120); verify(s.help.shown);
        const at = s.thumb.place + s.thumb.span / 2; mousePress(s, at, y);
        for (const x of [at + 40, 150, 240, 299, 340, 150, 20, -30]) {
            mouseMove(s, x, y); const g = told.tag, c = s.thumb.mapToItem(null, s.thumb.width / 2, s.thumb.height / 2); verify(g);
            const middle = Math.max(6 + g.width / 2, Math.min(t.width - 6 - g.width / 2, c.x)); verify(Math.abs(g.x + g.width / 2 - middle) <= 1, `${x}: ${g.x + g.width / 2} ${middle}`);
            compare(told.text, Math.round(s.value * 100) + "%"); verify(!s.help.shown);
            wait(60); const l = s.thumb.lensItem; if (s.thumb.lifted) verify(g.y + g.height <= l.y + l.pad + 1 || g.y >= l.y + l.height - l.pad - 1, "clear of the lens");
            verify(g.x >= 6 && g.y >= 6 && g.x + g.width <= t.width - 6);
        }
        compare(told.tag.opacity, 1); mouseRelease(s, -30, y); verify(!s.saying); tryVerify(() => !told.tag, 1000); wait(200); verify(!s.help.shown);
        s.forceActiveFocus(); keyClick(Qt.Key_Right); verify(s.saying); wait(150); compare(told.tag.opacity, 1); tryVerify(() => !told.tag, 2000);
        wait(400); s.value = 0.9; wait(200); verify(!told.tag, "not for a change from elsewhere"); s.destroy();
    }
    function test_valueTagUpright() {
        const s = spoken.createObject(t, { x: 200, y: 20, vertical: true, height: 200, value: 0.5 }), told = tagOf(s), x = s.width / 2; mousePress(s, x, s.thumb.y + s.thumb.height / 2);
        for (const y of [90, 60, 10, 150, 195]) {
            mouseMove(s, x, y); wait(60); const g = told.tag, c = s.thumb.mapToItem(null, s.thumb.width / 2, s.thumb.height / 2), l = s.thumb.lensItem;
            verify(Math.abs(g.y + g.height / 2 - Math.max(6 + g.height / 2, c.y)) <= 1); verify(g.x + g.width <= l.x + l.pad + 1);
        }
        mouseRelease(s, x, 195); tryVerify(() => !told.tag, 1000); s.destroy();
    }
    function test_cursor() { // BR-10
        const own = i => { for (const c of Array.from(i.children)) { if (c.beyond !== undefined && c.cursorShape !== undefined) return c; const deeper = own(c); if (deeper) return deeper; } return null; };
        const g = own(slider), k = own(sw), y = slider.height / 2, x = slider.thumb.place + slider.thumb.span / 2;
        compare(g.cursorShape, Qt.PointingHandCursor); compare(k.cursorShape, Qt.PointingHandCursor); compare(slider.cursorShape, Qt.ArrowCursor);
        mousePress(slider, x, y); mouseMove(slider, x + 20, y); compare(g.cursorShape, Qt.ClosedHandCursor); mouseRelease(slider, x + 20, y); compare(g.cursorShape, Qt.PointingHandCursor);
        compare(sw.cursorShape, Qt.PointingHandCursor);
        slider.enabled = false; mouseMove(slider, 100, y); compare(slider.refuses, true, "SForbidden takes over"); const plate = Array.from(Window.window.contentItem.children).find(c => c.isForbiddenPlate); tryCompare(plate, "visible", true); compare(plate.cursorShape, Qt.ForbiddenCursor); slider.enabled = true;
    }
}
