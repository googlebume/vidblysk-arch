import QtQuick
import QtTest
import "../kit"
import "../kit/SAnimMath.js" as Anim

TestCase {
    id: test
    name: "Gestures"; when: windowShown; width: 700; height: 560; visible: true
    property var log: []
    function said(): string { return log.join(" "); }
    function init() { log = []; Theme.reduceMotion = false; }
    function drag(item, x0, y0, x1, y1, steps, pause) {
        mousePress(item, x0, y0);
        for (let i = 1; i <= steps; i++) { mouseMove(item, x0 + (x1 - x0) * i / steps, y0 + (y1 - y0) * i / steps); wait(pause ?? 8); }
    }

    // --- Mathematics
    function test_projection() { fuzzyCompare(Anim.project(1000), 499, 0.001); fuzzyCompare(Anim.project(1000, 0.99), 99, 0.001); }
    function test_rubberBand() { verify(Anim.rubberBand(50, 200) < 50); verify(Anim.rubberBand(500, 200) < 200); compare(Anim.rubberBand(-50, 200), -Anim.rubberBand(50, 200)); compare(Anim.rubberClamp(5, 0, 10, 100), 5); }
    function test_velocity() {
        const s = [[0, 0, 0], [20, 10, 0], [40, 20, 0]];
        fuzzyCompare(Anim.velocityOf(s, 40)[0], 500, 0.001);
        compare(Anim.velocityOf(s, 150)[0], 0); // Stood still before the release
    }

    // --- Tap
    Rectangle { id: pad; width: 100; height: 100; color: "gray"
        STapGesture { id: two; count: 2; onTapped: at => test.log.push(`double ${at.x}`) }
        STapGesture { id: one; onTapped: at => test.log.push(`single ${at.x}`) }
        SGestureComposition { mode: "exclusive"; first: two; second: one } }
    function test_tap() {
        wait(two.interval + 60);
        mouseClick(pad, 30, 30); compare(said(), ""); // Waits for a second one
        tryVerify(() => said() === "single 30");
        log = [];
        mouseClick(pad, 40, 40); mouseClick(pad, 41, 40); wait(two.interval + 60);
        compare(said(), "double 41");
        log = [];
        drag(pad, 30, 30, 80, 30, 5); mouseRelease(pad, 80, 30); wait(two.interval + 60); compare(said(), ""); // Not a tap
    }

    // --- Long press
    Rectangle { id: slowPad; x: 110; width: 100; height: 100; color: "gray"
        SLongPressGesture { id: held; minimumDuration: 0.2; onHeld: test.log.push("held"); onCancelled: test.log.push("cancelled") } }
    function test_longPress() {
        mousePress(slowPad); wait(100); verify(held.pressing); verify(held.progress > 0.1); verify(held.progress < 1);
        tryVerify(() => said() === "held"); mouseRelease(slowPad); compare(held.stage, "possible"); compare(held.progress, 0);
        log = []; mousePress(slowPad); wait(60); mouseRelease(slowPad); compare(said(), "cancelled"); wait(250); compare(said(), "cancelled");
        log = []; drag(slowPad, 50, 50, 75, 50, 5, 4); compare(said(), "cancelled"); wait(250); mouseRelease(slowPad, 75, 50); compare(said(), "cancelled");
    }

    // --- Drag, inside of a scroll view
    Flickable { id: scroll; x: 220; width: 200; height: 200; contentHeight: 600
        Rectangle { id: box; y: 20; width: 80; height: 80; color: "blue"
            SDragGesture { id: mover; property point last; property point speed; property point end
                onStarted: test.log.push("start"); onEnded: { test.log.push("end"); last = translation; speed = velocity; end = predictedEndTranslation; } } } }
    function test_drag() {
        mousePress(box, 40, 40); mouseMove(box, 44, 40); wait(5); verify(!mover.active); // Less than minimumDistance
        for (let y = 40; y <= 120; y += 8) { mouseMove(box, 40, y); wait(8); }
        verify(mover.active); compare(mover.translation.y, 80);
        mouseRelease(box, 40, 120);
        compare(said(), "start end"); compare(scroll.contentY, 0); // The page did not scroll away
        compare(mover.last.y, 80); verify(mover.speed.y > 200); verify(mover.end.y > 150);
        verify(!mover.active); compare(mover.translation.y, 0);
        drag(box, 40, 40, 40, 100, 6); wait(200); mouseRelease(box, 40, 100); compare(mover.speed.y, 0); // A pause throws nothing
    }

    // --- Inertia
    SGestureInertia { id: coast; low: 0; high: 300; reach: 300 }
    function test_inertia() {
        coast.jump(10); coast.throwAt(400); tryCompare(coast, "running", false, 5000); fuzzyCompare(coast.value, 10 + Anim.project(400), 4); // The same as the projection
        coast.throwAt(3000); let top = 0; while (coast.running) { top = Math.max(top, coast.value); wait(5); } verify(top > 300); compare(coast.value, 300);
        coast.track(400); verify(coast.value > 300 && coast.value < 400); coast.throwAt(0); tryCompare(coast, "running", false, 3000); compare(coast.value, 300);
    }

    // --- Composition
    Rectangle { id: outer; y: 110; width: 200; height: 90; color: "gray"
        Rectangle { id: inner; x: 50; y: 20; width: 100; height: 50; color: "blue"; STapGesture { id: child; onTapped: test.log.push("child") } }
        STapGesture { id: father; onTapped: test.log.push("parent") }
        SGestureComposition { id: mix; first: child; second: father } }
    function test_composition_data() { return [{ tag: "child", says: "child" }, { tag: "highPriority", says: "parent" }, { tag: "simultaneous", says: "child parent" }]; }
    function test_composition(row) { mix.mode = row.tag; mouseClick(inner); wait(20); compare(log.slice().sort().join(" "), row.says); log = []; mouseClick(outer, 10, 10); wait(20); compare(said(), "parent"); }
    Rectangle { id: seqPad; y: 210; width: 200; height: 90; color: "gray"
        SLongPressGesture { id: seqHold; minimumDuration: 0.15; onHeld: test.log.push("held") }
        SDragGesture { id: seqDrag; onStarted: test.log.push("drag"); onEnded: test.log.push("end") }
        SGestureComposition { mode: "sequenced"; first: seqHold; second: seqDrag } }
    function test_sequence() {
        drag(seqPad, 20, 20, 100, 20, 6, 4); mouseRelease(seqPad, 100, 20); wait(20); compare(said(), ""); // Too early
        mousePress(seqPad, 20, 20); wait(250); for (let x = 20; x <= 80; x += 10) { mouseMove(seqPad, x, 20); wait(8); } mouseRelease(seqPad, 80, 20); compare(said(), "held drag end");
    }

    // --- GestureState
    Rectangle { id: pullPad; y: 310; width: 100; height: 60; color: "gray"; SDragGesture { id: pull; minimumDistance: 1 } }
    SGestureState { id: gestureState; gesture: pull; updating: pull.translation.x; resetVelocity: pull.velocity.x }
    function test_gestureState() { compare(gestureState.value, 0); drag(pullPad, 10, 10, 60, 10, 5); compare(gestureState.value, 50); mouseRelease(pullPad, 60, 10); verify(gestureState.value !== 0); tryCompare(gestureState, "running", false, 3000); compare(gestureState.value, 0); }

    // --- Wheel instead of a pinch
    Rectangle { id: wheelPad; y: 380; width: 100; height: 80; color: "gray"
        SMagnifyGesture { id: magnify; property real most: 1; onChanged: most = magnification; onEnded: test.log.push("magnified") }
        SRotateGesture { id: rotate; property real most: 0; onChanged: most = angle; onEnded: test.log.push("rotated") } }
    function test_wheel() {
        mouseWheel(wheelPad, 25, 40, 0, 120, Qt.NoButton, Qt.ControlModifier); verify(magnify.active); verify(magnify.most > 1.1); fuzzyCompare(magnify.startAnchor.x, 0.25, 0.01); verify(!rotate.active);
        tryCompare(magnify, "active", false); compare(magnify.magnification, 1); compare(said(), "magnified");
        mouseWheel(wheelPad, 25, 40, 0, 120, Qt.NoButton, Qt.ShiftModifier); compare(rotate.most, 15); tryCompare(rotate, "active", false); compare(said(), "magnified rotated");
        magnify.most = 1; mouseWheel(wheelPad, 25, 40, 0, 120); compare(magnify.most, 1); // The plain wheel scrolls
    }

    // --- Drag and drop
    SDraggable { id: token; x: 440; y: 10; width: 60; height: 30; items: ["a"]; companions: [token2]; onDragEnded: op => test.log.push(op); Rectangle { anchors.fill: parent; color: "orange" } }
    SDraggable { id: token2; x: 510; y: 10; width: 60; height: 30; items: ["b"]; Rectangle { anchors.fill: parent; color: "purple" } }
    SDropDestination { id: good; x: 440; y: 80; width: 100; height: 80; springLoading: true; springDelay: 0.15; onDropped: s => test.log.push("got:" + s.items.join("+")); onSpringLoaded: test.log.push("open"); onExited: test.log.push("exit") }
    SDropDestination { id: bad; x: 550; y: 80; width: 100; height: 80; types: ["file"]; onDropped: test.log.push("wrong") }
    function test_drop() {
        mousePress(token, 10, 10); mouseMove(token, 12, 10); wait(5); verify(!token.dragging);
        for (let y = 10; y <= 100; y += 10) { mouseMove(token, 20, y); wait(8); }
        verify(token.carried); verify(token.away && token2.away); // Both are under the pointer
        compare(token.preview.x, 460); compare(token.preview.y, 110); // Exactly at the pointer
        tryVerify(() => good.isTargeted); compare(good.session.operation, "move");
        mouseRelease(token, 20, 100);
        tryVerify(() => said() === "move got:a+b"); tryCompare(token, "dragging", false, 3000); verify(!token.away && !token2.away); verify(!good.isTargeted);
    }
    function test_refused() {
        drag(token, 10, 10, 150, 110, 10); tryVerify(() => bad.isRefused); verify(!bad.isTargeted);
        mouseRelease(token, 150, 110); compare(log[log.length - 1], "cancel"); compare(token.preview.stage, "returning"); verify(token.away);
        tryCompare(token, "dragging", false, 3000); verify(!token.away); verify(said().indexOf("got") < 0);
    }
    function test_escape() {
        drag(token, 10, 10, 20, 100, 8); tryVerify(() => good.isTargeted);
        keyClick(Qt.Key_Escape); verify(!token.carried); compare(log[log.length - 1], "cancel"); verify(!good.isTargeted);
        mouseMove(token, 30, 105); mouseRelease(token, 30, 105); tryCompare(token, "dragging", false, 3000); verify(said().indexOf("got") < 0);
    }
    function test_springLoading() { drag(token, 10, 10, 20, 100, 8); tryVerify(() => said().indexOf("open") >= 0, 2000); mouseMove(token, 20, 10); wait(30); verify(said().indexOf("exit") > 0); mouseRelease(token, 20, 10); tryCompare(token, "dragging", false, 3000); }
    function test_copyKey() { compare(good.propose({ external: false, wantsCopy: true }), "copy"); compare(good.propose({ external: true, wantsCopy: false }), "copy"); }
    function test_outside() {
        const file = good.outside({ hasUrls: true, urls: [Qt.url("file:///tmp/a.txt")], hasText: true, text: "x" }); compare(file.type, "file"); verify(!good.takes(file)); verify(bad.takes(file));
        verify(bad.enter(file)); verify(bad.perform(Qt.point(1, 1))); tryVerify(() => said() === "wrong"); compare(good.outside({ hasUrls: false, hasText: true, text: "x" }).type, "text");
    }

    // --- Reorder
    SReorderContainer { id: list; x: 440; y: 200; width: 120; itemHeight: 30; model: ["a", "b", "c", "d"]; onMoved: (from, to) => test.log.push(`${from}>${to}`); delegate: Rectangle { color: "teal"; border.width: 1 } }
    SReorderContainer { id: grid; x: 440; y: 360; columns: 3; itemWidth: 50; itemHeight: 50; model: ["a", "b", "c", "d", "e"]; delegate: Rectangle { color: "pink" } }
    function test_reorder() {
        drag(list, 60, 15, 60, 90, 10); compare(list.values.join(""), "bcad"); verify(list.carried === 0);
        mouseRelease(list, 60, 90); compare(said(), "0>2"); compare(list.carried, -1); wait(500);
        log = []; drag(list, 60, 15, 60, 110, 10); keyClick(Qt.Key_Escape); compare(list.values.join(""), "bcad"); mouseRelease(list, 60, 110); wait(500); compare(said(), "");
        mouseClick(list, 60, 15); keyClick(Qt.Key_Down, Qt.AltModifier); compare(list.values.join(""), "cbad"); keyClick(Qt.Key_Up, Qt.AltModifier); keyClick(Qt.Key_Up, Qt.AltModifier); compare(list.values.join(""), "bcad"); // The edge
        drag(grid, 25, 25, 85, 80, 10); mouseRelease(grid, 85, 80); compare(grid.values.join(""), "bcdea"); wait(400);
    }

    // --- Jelly and the landing of a dropped card
    Rectangle { id: jellyStage; anchors.fill: parent; z: 10; visible: false; color: "gray"
        SJelly { id: jelly; x: 40; y: 40; width: 120; height: 80; draggable: true; Rectangle { anchors.fill: parent; color: "purple" } }
        SJelly { id: placed; x: parent.width - 100; y: 200; width: 80; height: 60; Rectangle { anchors.fill: parent; color: "teal" } } }
    function test_jelly() {
        jellyStage.visible = true; drag(jellyStage, 60, 60, 200, 100, 10); fuzzyCompare(jelly.x, 180, 0.5); fuzzyCompare(jelly.y, 80, 0.5); compare(jelly.grip, Qt.point(20, 20)); verify(jelly.swinging); verify(Math.abs(jelly.farLag.x) > 2, "what is far stays behind");
        mouseRelease(jellyStage, 200, 100); tryCompare(jelly, "swinging", false, 5000); compare(jelly.farLag, Qt.point(0, 0)); verify(jelly.x >= 0 && jelly.x <= jellyStage.width - jelly.width);
        jellyStage.anchors.rightMargin = 50; wait(60); verify(!placed.swinging, "the layout does not shake it"); jellyStage.anchors.rightMargin = 0; wait(60);
        Theme.reduceMotion = true; jelly.x = 100; jelly.poke(500, 0); wait(40); verify(!jelly.swinging);
    }
    function cleanup() { jellyStage.visible = false; jellyStage.anchors.rightMargin = 0; Theme.reduceMotion = false; }
}
