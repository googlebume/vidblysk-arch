import QtQuick
import QtTest
import "../kit"
import "../kit/SAnimMath.js" as Anim
import "../kit/SAnimTransitions.js" as T

TestCase {
    id: test
    name: "Animation"; when: windowShown; width: 600; height: 420; visible: true

    SSpringValue { id: spring; response: 0.3; dampingFraction: 0.7; onCompleted: spy.completed++; onSettled: spy.settled++ }
    SAnimatedValue { id: value; onCompleted: spy.settled++ }
    SAnimatedValue { id: value2; target: spy.flag ? 1 : 0 }
    QtObject { id: spy; property int completed: 0; property int settled: 0; property int done: 0; property int closed: 0; property int restored: 0; property bool flag: false }
    function init() { Theme.reduceMotion = false; Theme.slow = 1; spring.response = 0.3; spring.dampingFraction = 0.7; spring.jump(0); value.animation = null; value.set(0); spy.completed = 0; spy.settled = 0; spy.done = 0; }
    function cleanupTestCase() { Theme.reduceMotion = false; Theme.slow = 1; }

    // --- The exact spring
    function rk4(d, v, seconds, response, z) { // An independent solution
        const w = 2 * Math.PI / response, n = Math.ceil(seconds / 0.0001), h = seconds / n, f = (x, u) => -w * w * x - 2 * z * w * u;
        for (let i = 0; i < n; i++) {
            const k1 = f(d, v), k2 = f(d + h / 2 * v, v + h / 2 * k1), k3 = f(d + h / 2 * (v + h / 2 * k1), v + h / 2 * k2), k4 = f(d + h * (v + h / 2 * k2), v + h * k3);
            d += h * v + h * h / 6 * (k1 + k2 + k3);
            v += h / 6 * (k1 + 2 * k2 + 2 * k3 + k4);
        }
        return [d, v];
    }
    function test_formula_data() { return [{ tag: "bouncy", z: 0.7 }, { tag: "smooth", z: 1 }, { tag: "flat", z: 1.8 }, { tag: "free", z: 0 }]; }
    function test_formula(row) {
        for (const t of [0.02, 0.1, 0.35, 0.8]) {
            const a = Anim.springStep(-1, 5, t, 0.5, row.z), b = rk4(-1, 5, t, 0.5, row.z);
            fuzzyCompare(a[0], b[0], 1e-6);
            fuzzyCompare(a[1], b[1], 1e-5);
        }
    }
    function test_frameRateDoesNotMatter() {
        const at = fps => { let s = [-100, 300]; for (let i = 0; i < fps / 5; i++) s = Anim.springStep(s[0], s[1], 1 / fps, 0.4, 0.75); return s[0]; };
        fuzzyCompare(at(30), at(240), 1e-9);
    }
    function test_parameters() {
        fuzzyCompare(Anim.dampingFor(0.3), 0.7, 1e-9);
        fuzzyCompare(Anim.dampingFor(-0.5), 2, 1e-9);
        fuzzyCompare(Anim.bounceFor(2), -0.5, 1e-9);
        const w = 2 * Math.PI / 0.5, p = Anim.fromPhysics(1, w * w, 2 * 0.7 * w);
        fuzzyCompare(p[0], 0.5, 1e-9); fuzzyCompare(p[1], 0.7, 1e-9);
    }
    function test_springKeepsSpeed() {
        spring.target = 100;
        tryVerify(() => spring.value > 30);
        const v = spring.velocity;
        verify(v > 0);
        spring.target = -100; // Turned back: still goes forward at first
        compare(spring.velocity, v);
        tryCompare(spring, "running", false);
        compare(spring.value, -100); compare(spring.velocity, 0);
    }
    function test_springSleeps() { spring.target = 10; tryCompare(spring, "running", false, 3000); compare(spring.value, 10); compare(spy.completed, 1); compare(spy.settled, 1); }
    function test_initialVelocity() { spring.dampingFraction = 1; spring.animateTo(0, 2000); tryVerify(() => spring.value > 20); tryCompare(spring, "running", false, 3000); compare(spring.value, 0); }
    function test_track() { spring.target = 100; wait(40); spring.track(55); verify(!spring.running); compare(spring.value, 55); }
    function test_slowAndReduce() { Theme.slow = 5; compare(spring.pace, 1.5); Theme.slow = 1; Theme.reduceMotion = true; compare(spring.pace, 0.12); compare(spring.damping, 1); }

    // --- Curves and modifiers
    function test_curves() {
        fuzzyCompare(Anim.linear(1).at(0.3), 0.3, 1e-4);
        fuzzyCompare(Anim.easeInOut(1).at(0.5), 0.5, 1e-4);
        verify(Anim.easeIn(1).at(0.3) < 0.3); verify(Anim.easeOut(1).at(0.3) > 0.3);
        compare(Anim.easeIn(1).at(0), 0); compare(Anim.easeIn(1).at(2), 1);
        for (const name in Anim.presets) { const a = Anim.resolve(name); fuzzyCompare(a.at(a.total + 1), 1, 0.01); compare(a.at(0), 0); }
    }
    function test_modifiers() {
        const a = Anim.linear(1);
        compare(a.delay(0.5).at(0.4), 0); fuzzyCompare(a.delay(0.5).at(1), 0.5, 1e-4);
        fuzzyCompare(a.speed(2).at(0.25), 0.5, 1e-4);
        const twice = a.repeatCount(2, true); fuzzyCompare(twice.at(0.75), 0.75, 1e-4); fuzzyCompare(twice.at(1.25), 0.75, 1e-4); compare(twice.total, 2);
        fuzzyCompare(a.repeatForever(false).at(10.25), 0.25, 1e-4); compare(a.repeatForever().total, Infinity);
        compare(Anim.bouncy(0.5).speed(2).spring[0], 0.25); // Still a spring
    }
    function test_curvesAdd() { // A curve in flight: no jump of the value
        value.animation = Anim.linear(0.3);
        value.target = 100;
        tryVerify(() => value.value > 30);
        const before = value.value;
        value.target = 0;
        fuzzyCompare(value.value, before, 0.001);
        tryCompare(value, "running", false); compare(value.value, 0);
    }
    function test_foreverStops() { value.animation = Anim.linear(0.1).repeatForever(); value.target = 1; wait(350); verify(value.running); value.animation = Anim.smooth(0.1); value.target = 0; tryCompare(value, "running", false); compare(value.value, 0); }

    // --- withAnimation, Transaction
    function test_withAnimation() {
        spy.flag = false;
        Anim.withAnimation(Anim.linear(0.1), () => spy.flag = true, () => spy.done++);
        verify(value2.running); compare(spy.done, 0);
        tryCompare(spy, "done", 1); compare(value2.value, 1);
        spy.flag = false; verify(!value2.running); compare(value2.value, 0); // Outside: at once
        Anim.withTransaction({ animation: Anim.bouncy(), disablesAnimations: true }, () => spy.flag = true);
        compare(value2.value, 1);
        Anim.withAnimation(Anim.linear(0.1), () => {}, () => spy.done++); compare(spy.done, 2); // Nothing to move
    }
    function test_removedIsLater() {
        const at = {}, begin = Date.now();
        spy.flag = false;
        Anim.withAnimation(Anim.bouncy(0.3), () => spy.flag = true, () => at.logical = Date.now() - begin);
        tryVerify(() => at.logical !== undefined); verify(value2.running);
        Anim.withAnimation(Anim.bouncy(0.3), () => spy.flag = false, () => at.removed = value2.running, "removed");
        tryVerify(() => at.removed !== undefined); verify(!at.removed);
    }

    // --- Transition
    STransition { id: tr; x: 20; y: 20; transition: T.slide(); animation: Anim.linear(0.2); onRemoved: spy.done++; Rectangle { width: 80; height: 60; color: "red" } }
    function test_transition() {
        verify(tr.present); compare(tr.implicitWidth, 80);
        tr.shown = false;
        verify(tr.present);
        tryVerify(() => tr.part("x") > 20); // Leaves to the trailing edge
        tr.shown = true; // Turned back
        tryCompare(tr, "moving", false); verify(tr.present); fuzzyCompare(tr.part("x"), 0, 0.001); compare(spy.done, 0);
        tr.shown = false;
        tryCompare(tr, "present", false); compare(spy.done, 1);
        tr.shown = true; verify(tr.part("x") < -60); // Comes from the leading edge
        tryCompare(tr, "moving", false);
    }
    function test_transitionReduced() { Theme.reduceMotion = true; tr.shown = false; compare(tr.part("x"), 0); tryCompare(tr, "present", false); tr.shown = true; tryCompare(tr, "moving", false); }
    function test_combined() {
        const s = { width: 100, height: 50 }, t = T.asymmetric(T.scale(0.5), T.move("bottom").combined(T.opacity()));
        compare(t.enter(s).scale, 0.5); compare(t.leave(s).y, 50); compare(t.leave(s).opacity, 0);
        compare(T.push("trailing").enter(s).x, 100); compare(T.push("trailing").leave(s).x, -100);
    }

    // --- Numbers
    SNumericText { id: number; x: 20; y: 120; text: "12,49"; value: 1249 }
    function test_numericText() {
        const alive = () => number.children.filter(c => c.roll !== undefined && !c.gone).map(c => c.glyph).join("");
        number.text = "12,50"; number.value = 1250; wait(60);
        verify(number.children.filter(c => c.gone).length === 2); // Only 4 and 9 leave
        number.text = "9,99"; number.value = 999; wait(60);
        verify(number.children.filter(c => c.gone && c.glyph === "5").every(c => c.roll.target === 1)); // Falls: the old ones leave down
        tryVerify(() => number.children.filter(c => c.gone).length === 0, 3000);
        compare(alive().split("").sort().join(""), ",999");
        for (let i = 0; i < 12; i++) { number.text = String(i * 37) + ",0"; wait(12); } // Fast
        tryVerify(() => number.children.filter(c => c.roll !== undefined).length === 5, 3000);
    }

    // --- Phases and keyframes
    SPhaseAnimator { id: phases; phases: ["a", "b", "c"]; trigger: spy.done; animation: p => Anim.linear(0.05); onFinished: spy.settled++ }
    function test_phases() { compare(phases.phase, "a"); phases.play(); compare(phases.phase, "b"); tryCompare(phases, "phase", "c"); tryCompare(phases, "phase", "a"); tryVerify(() => spy.settled > 0); wait(100); compare(phases.phase, "a"); }
    SKeyframeAnimator { id: keys; initialValue: ({ x: 0, y: 5 }); tracks: ({ x: [Anim.linearKeyframe(10, 0.1), Anim.cubicKeyframe(20, 0.1), Anim.moveKeyframe(50), Anim.springKeyframe(0, 0.3, 0.2)], y: [Anim.linearKeyframe(6, 0.1)] }) }
    function test_keyframes() {
        fuzzyCompare(keys.at(0.05).x, 5, 1e-6); fuzzyCompare(keys.at(0.1).x, 10, 1e-6); fuzzyCompare(keys.at(0.19999).x, 20, 0.01);
        fuzzyCompare(keys.at(0.2).x, 50, 1e-6); verify(Math.abs(keys.at(0.5).x) < 0.2); fuzzyCompare(keys.at(0.4).y, 6, 1e-6);
        fuzzyCompare(keys.duration, 0.5, 1e-9);
        keys.play(); tryVerify(() => keys.value.x > 3); tryCompare(keys, "running", false); verify(Math.abs(keys.value.x) < 0.2);
    }
    function test_cubicIsSmooth() { // No break of the speed between two cubic keyframes
        const t = Anim.keyframeTrack(0, [Anim.cubicKeyframe(10, 0.2), Anim.cubicKeyframe(30, 0.2), Anim.cubicKeyframe(0, 0.2)]), h = 1e-5;
        for (const at of [0.2, 0.4]) fuzzyCompare((t.at(at) - t.at(at - h)) / h, (t.at(at + h) - t.at(at)) / h, 0.1);
    }

    // --- Symbols
    SSymbolEffect { id: symbol; x: 200; y: 120; name: "notifications"; trigger: spy.completed }
    SSymbolEffect { id: pulse; x: 250; y: 120; name: "mic"; effect: "pulse" }
    function test_symbols() {
        symbol.play(); wait(60); symbol.play(); wait(60);
        symbol.name = "lock"; symbol.name = "lock_open"; compare(symbol.current, "lock_open");
        pulse.play(); verify(pulse.looping); tryCompare(pulse, "looping", false, 3000); compare(pulse.turn, 0); // One turn, then rest
        pulse.isActive = true; verify(pulse.looping); pulse.isActive = false; tryCompare(pulse, "looping", false, 3000);
        Theme.reduceMotion = true; pulse.isActive = true; verify(!pulse.looping); pulse.isActive = false;
    }

    // --- TimelineView
    STimelineView { id: line; schedule: "periodic"; interval: 0.05; paused: true; onTick: spy.completed++ }
    function test_timeline() { const n = spy.completed; wait(120); compare(spy.completed, n); line.paused = false; wait(300); verify(spy.completed - n >= 4); line.paused = true; const m = spy.completed; wait(120); compare(spy.completed, m); }

    // --- Matched geometry
    Item {
        id: stage; x: 300; y: 180; width: 280; height: 220
        Rectangle { id: card; x: 100; y: 80; width: 80; height: 60; color: "green" }
        SMatchedGeometry { id: zoom; anchors.fill: parent; source: card; compact: Rectangle { color: "green" } detail: Rectangle { color: "blue" } onClosed: spy.closed++ }
    }
    function test_zoom() {
        zoom.open = true; tryVerify(() => zoom.progress > 0.3); verify(zoom.progress < 1);
        mousePress(stage, 140, 110); // Caught in flight: it stops
        const p = zoom.progress; wait(80); compare(zoom.progress, p);
        mouseRelease(stage, 140, 110); tryCompare(zoom, "flying", false, 3000); compare(zoom.progress, 1); // Goes on
        mousePress(stage, 140, 60);
        for (let y = 60; y <= 200; y += 10) { mouseMove(stage, 140, y); wait(8); }
        verify(zoom.progress < 0.8);
        mouseRelease(stage, 140, 200);
        verify(!zoom.open); tryCompare(zoom, "present", false, 3000); compare(spy.closed, 1);
        zoom.open = true; tryCompare(zoom, "flying", false, 3000);
        mousePress(stage, 140, 60); for (let y = 60; y <= 90; y += 5) { mouseMove(stage, 140, y); wait(8); } wait(150); mouseRelease(stage, 140, 90); // A small pull without speed
        verify(zoom.open); tryCompare(zoom, "progress", 1, 3000); zoom.open = false; tryCompare(zoom, "present", false, 3000);
    }

    SAnimText { id: letters; x: 20; y: 300; width: 250; text: "Слово за словом"; shown: true }
    function test_text() { tryCompare(letters, "running", false, 3000); letters.shown = false; wait(80); letters.shown = true; tryCompare(letters, "running", false, 3000); compare(letters.head.value, letters.count); letters.play(); verify(letters.head.value < 2);
        const first = letters.children[0].children[0].children[0]; compare(first.opacity, 0); tryCompare(first, "opacity", 1, 3000); // Every letter comes back
        letters.shown = false; tryCompare(first, "opacity", 0, 3000); letters.shown = true; }

    // --- Rubber, genie, tilt
    Rectangle {
        id: rubberStage
        anchors.fill: parent; z: 10; visible: false; color: "gray"
        SElastic { id: rubber; x: 260; y: 40; Rectangle { width: 60; height: 60; radius: 12; color: "orange" } }
        Item { id: cage; x: 20; y: 20; width: 90; height: 90; SElastic { id: caged; x: 20; y: 20; within: cage; Rectangle { width: 50; height: 50; radius: 10; color: "teal" } } }
        SElastic { id: magnet; x: 440; y: 60; magnetic: true; Rectangle { width: 50; height: 50; radius: 10; color: "blue" } }
        SHull { id: bed; x: 100; y: 180; width: 232; height: 48; radius: 24 }
        SElasticGroup { id: group; x: 104; y: 184; width: 224; height: 40; hull: bed; Row { spacing: 6; Repeater { id: balls; model: 5; SElastic { Rectangle { width: 40; height: 40; radius: 20; color: "purple" } } } } }
        Rectangle { id: rubber_win; x: 20; y: 250; width: 160; height: 80; color: "white" }
        Rectangle { id: rubber_tile; x: 300; y: 380; width: 30; height: 30; color: "teal" }
        SGenie { id: genie; anchors.fill: parent; window: rubber_win; tile: rubber_tile; onLanded: spy.done++; onRestored: spy.restored++ }
        SParallaxTilt { id: tilt; x: 440; y: 250; width: 100; height: 120; Rectangle { anchors.fill: parent; color: "indigo" } }
    }
    function pull(item, x, y, dx, dy) { mousePress(item, x, y); for (let i = 1; i <= 8; i++) { mouseMove(item, x + dx * i / 8, y + dy * i / 8); wait(8); } }
    function area(item) { const m = item.children[0].transform[0].matrix; return m.m11 * m.m22 - m.m12 * m.m21; }
    function test_elastic() {
        rubberStage.visible = true; pull(rubber, 30, 30, 90, 20); wait(200);
        verify(rubber.offsetX > 40 && rubber.offsetX < 90, rubber.offsetX); verify(rubber.stretch > 0.1); fuzzyCompare(area(rubber), 1, 1e-4);
        let low = 0; mouseRelease(rubber, 120, 50); for (let i = 0; i < 25; i++) { wait(12); low = Math.min(low, rubber.offsetX); }
        verify(low < -2, "it wobbles past its place: " + low); tryCompare(rubber, "moving", false, 4000); compare(rubber.offsetX, 0); compare(rubber.stretch, 0);
    }
    function test_elasticStaysInside() {
        rubberStage.visible = true; pull(caged, 25, 25, 300, -200); wait(300); verify(caged.offsetX <= 20 && caged.offsetY >= -20); verify(caged.offsetX > 10); mouseRelease(caged, 325, -175); tryCompare(caged, "moving", false, 4000);
    }
    function test_elasticReduced() { rubberStage.visible = true; Theme.reduceMotion = true; pull(rubber, 30, 30, 90, 20); wait(150); compare(rubber.offsetX, 0); compare(rubber.stretch, 0); mouseRelease(rubber, 120, 50); }
    function test_magnetic() { rubberStage.visible = true; mouseMove(rubberStage, 400, 85); mouseMove(rubberStage, 425, 85); tryVerify(() => magnet.offsetX < -3); mouseMove(rubberStage, 200, 400); tryCompare(magnet, "moving", false, 4000); compare(magnet.offsetX, 0); }
    function test_elasticGroup() {
        rubberStage.visible = true; const at = i => Math.hypot(balls.itemAt(i).offsetX, balls.itemAt(i).offsetY);
        pull(balls.itemAt(0), 20, 20, -40, 60); wait(700);
        for (let i = 0; i < 4; i++) verify(at(i) > at(i + 1), `${i}: ${at(i)} > ${at(i + 1)}`);
        verify(at(4) > 0.5); verify(bed.pulled, "the surface goes along");
        const p = balls.itemAt(0), c = p.mapToItem(bed, 20 + p.offsetX, 20 + p.offsetY);
        for (let a = 0; a < 6.28; a += 0.4) verify(bed.outlineAt(c.x + Math.cos(a) * 17, c.y + Math.sin(a) * 17) < 1, "inside of it at " + a);
        mouseRelease(balls.itemAt(0), -20, 80); tryVerify(() => { for (let i = 0; i < 5; i++) if (balls.itemAt(i).moving) return false; return true; }, 5000); tryVerify(() => !bed.pulled);
    }
    function test_genie() {
        rubberStage.visible = true; spy.restored = 0; genie.minimized = true; tryVerify(() => genie.progress > 0.3); compare(rubber_win.opacity, 0); const p = genie.progress; genie.minimized = false; verify(genie.progress >= p - 0.05, "turns round where it is");
        tryCompare(genie, "moving", false, 4000); compare(rubber_win.opacity, 1); compare(spy.restored, 1); compare(spy.done, 0);
        genie.minimized = true; tryCompare(spy, "done", 1, 4000); compare(genie.progress, 1); genie.minimized = false; tryCompare(genie, "moving", false, 4000); compare(rubber_win.opacity, 1);
    }
    function test_tilt() {
        rubberStage.visible = true; mouseMove(tilt, 50, 60); mouseMove(tilt, 95, 5); tryVerify(() => tilt.tiltX > 0.7 && tilt.tiltY < -0.7); verify(tilt.shiftX(1) > 5); mouseMove(rubberStage, 200, 400); tryCompare(tilt, "moving", false, 4000); compare(tilt.tiltX, 0);
    }
    function cleanup() { rubberStage.visible = false; }
}
