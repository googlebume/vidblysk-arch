import QtQuick
import QtTest
import "../kit"

/** Theme.springPace and Theme.springBounce reach the springs that do their own arithmetic */
TestCase {
    id: tc
    name: "SpringTaste"; when: windowShown; width: 500; height: 300; visible: true
    SLayoutMover { id: mover }
    Rectangle { id: body; width: 10; height: 10; color: "teal" }
    SListSpring { id: listSpring; dampingFraction: 0.6 }
    SNavSpring { id: navSpring; epsilon: 0.1; dampingFraction: 0.6 }
    SDateGlide { id: dateGlide; epsilon: 0.1; dampingFraction: 0.6 }
    SSpringValue { id: exact; response: 0.4; dampingFraction: 0.6 }
    SScrollAxis { id: axis; view: 100; content: 1000 }
    SFlowSelection { id: flow; height: 20 }
    Rectangle { id: shaken; y: 60; width: 100; height: 20; color: "gray"; SShake { id: shake; target: shaken } }
    SJelly { id: jelly; y: 100; width: 80; height: 60; Rectangle { anchors.fill: parent; color: "purple" } }
    SChart { id: chart; x: 200; width: 280; height: 200; visibleDomain: 10; SBarMark { data: Array.from({ length: 50 }, (_, i) => ({ x: "k" + i, y: 5 + i % 7 })); x: "x"; y: "y" } }
    SElastic { id: rubber; x: 100; y: 200; Rectangle { width: 40; height: 40; color: "orange" } }
    // go: starts, 0 to 100. at: where it is. busy
    readonly property var springs: ({
        SLayoutMover: { go: () => { mover.going = []; mover.dampingFraction = 0.6; mover.move(body, 0, 0, -1, -1); mover.move(body, 100, 0, -1, -1); }, at: () => body.x, busy: () => mover.moving },
        SListSpring: { go: () => { listSpring.hold(0); listSpring.go(100, 0); }, at: () => listSpring.value, busy: () => listSpring.running },
        SNavSpring: { go: () => { navSpring.jump(0); navSpring.go(100, 0); }, at: () => navSpring.value, busy: () => navSpring.running },
        SDateGlide: { go: () => { dateGlide.set(0); dateGlide.go(100, 0); }, at: () => dateGlide.value, busy: () => dateGlide.moving },
        SSpringValue: { go: () => { exact.jump(0); exact.target = 100; }, at: () => exact.value, busy: () => exact.running },
        SScrollAxis: { go: () => { axis.scrollTo(0, false); axis.scrollTo(100, true); }, at: () => axis.offset, busy: () => axis.springing, calm: true },
        SChart: { go: () => { chart.scrollX = 0; chart.glide(100); }, at: () => chart.scrollX, busy: () => Math.abs(chart.scrollX - 100) > 0.001, calm: true },
        SFlowSelection: { go: () => { flow.stop(); flow.go(Qt.rect(0, 0, 50, 20), () => Qt.rect(100, 0, 50, 20)); }, at: () => flow.flowing ? flow.now[1] - 50 : 100, busy: () => flow.flowing },
    })
    function init() { Theme.reduceMotion = false; Theme.slow = 1; Theme.springPace = 1; Theme.springBounce = 1; }
    function cleanupTestCase() { init(); }
    function run(s) { // Seconds to the half of the way, highest place
        s.go(); const from = Date.now(); let half = 0, top = 0;
        while (s.busy() && Date.now() - from < 6000) { wait(1); const x = s.at(); if (!half && x >= 50) half = Date.now() - from; top = Math.max(top, x); }
        verify(!s.busy()); fuzzyCompare(s.at(), 100, 0.5); return { half: half, top: top };
    }
    function test_taste_data() { return Object.keys(springs).map(name => ({ tag: name })); }
    function test_taste(row) {
        const s = springs[row.tag]; Theme.slow = 3; // Longer than the jitter of the frames
        const plain = run(s); if (!s.calm) verify(plain.top > 100.3, "it bounces at 1: " + plain.top);
        Theme.springPace = 2; const slow = run(s); verify(slow.half / plain.half > 1.6 && slow.half / plain.half < 2.5, `${plain.half} ms, at pace 2 ${slow.half} ms`);
        Theme.springPace = 1; Theme.springBounce = 0; verify(run(s).top < 100.1, "no bounce");
    }
    function lengthOf(start, busy) { start(); verify(busy()); const from = Date.now(); while (busy() && Date.now() - from < 8000) wait(1); return Date.now() - from; }
    function test_pushes_data() { return [{ tag: "SShake", go: () => shake.start(), busy: () => shake.running, side: () => shake.push[0] }, { tag: "SJelly", go: () => jelly.poke(900, 0), busy: () => jelly.swinging, side: () => jelly.near[0] - jelly.x }]; }
    function test_pushes(row) {
        const low = () => { let least = 0; row.go(); while (row.busy()) { wait(1); least = Math.min(least, row.side()); } return least; };
        const plain = lengthOf(row.go, row.busy); verify(low() < -0.5);
        Theme.springPace = 2; const slow = lengthOf(row.go, row.busy); verify(slow / plain > 1.6 && slow / plain < 2.5, `${plain} ${slow}`);
        Theme.springPace = 1; Theme.springBounce = 0; verify(low() > -0.3);
    }
    function test_wheelIsTheHand() { Theme.springPace = 3; axis.scrollTo(0, false); axis.notch(60); compare(axis.response, 0.2); axis.scrollTo(300, true); compare(axis.response, 1.5); axis.scrollTo(0, false);
        mousePress(rubber, 20, 20); mouseMove(rubber, 40, 20); mouseMove(rubber, 60, 20); tryVerify(() => rubber.held); let pace = 0; for (const c of rubber.resources) if (c instanceof SSpringValue) pace = Math.max(pace, c.pace); fuzzyCompare(pace, 0.1, 0.001); mouseRelease(rubber, 60, 20);
    }
}
