import QtQuick
import QtTest
import "../kit"
TestCase { // Menus and quick actions come as fast as an alert, and can be turned round on the way
    id: t; name: "Pace"; when: windowShown; width: 900; height: 760; visible: true
    Rectangle { id: scene; anchors.fill: parent; color: Theme.windowBg }
    SPopUpButton { id: pop; x: 350; y: 300; options: ["Small", "Medium", "Large", "Huge", "Other", "Last"]; selection: "Medium" }
    SMenuButton { id: below; x: 350; y: 400; text: "Menu"; items: ["A", "B", "C", "D", "E", "F"].map(x => ({ text: x + " item" })) }
    SContextMenu { id: ctx; x: 50; y: 50; width: 100; height: 100; items: ["A", "B", "C", "D", "E", "F"].map(x => ({ text: x + " item" })) }
    SQuickActions { id: qa; x: 420; y: 560; items: ["add", "edit", "send", "star", "flag"].map(i => ({ icon: i, text: i })) }
    SQuickActions { id: ring; x: 600; y: 100; contextual: true; items: ["add", "edit", "send", "star", "flag"].map(i => ({ icon: i, text: i })); Rectangle { width: 100; height: 100; color: "gray" } }
    SButton { id: src; x: 100; y: 600; text: "Source" }
    SAlert { id: alert; source: src; title: "Question?"; message: "Text" }
    SPopover { id: popover; source: src; Rectangle { width: 200; height: 150; color: "transparent" } }
    function find(i, f) { if (!i) return null; if (f(i)) return i; for (const c of Array.from(i.children ?? []).concat(Array.from(i.data ?? []))) { const r = c && c !== i && c.parent === i ? find(c, f) : null; if (r) return r; } return null; }
    function morphOf(p) { return find(p, i => i.contentOpacity !== undefined && i.progress !== undefined); }
    function menuState(m) { const p = m.panelAt(0); return p && p.drawn ? { size: p.grown, text: p.legible * p.opacity, there: true } : { size: 0, text: 0, there: false }; }
    function qaState(q) { if (!q.taken && !q.contextual || !q.now.length || !q.surface.visible) return { size: 0, text: 0, there: false }; let least = 1; q.actions.forEach((a, i) => { const s = q.slots[i], d = Math.hypot(s.x - q.origin.x, s.y - q.origin.y), n = Math.hypot(q.now[i * 3] - s.x, q.now[i * 3 + 1] - s.y); least = Math.min(least, 1 - n / d, q.now[i * 3 + 2] / q.actionSize); }); let most = 0; q.actions.forEach((a, i) => { const s = q.slots[i], d = Math.hypot(s.x - q.origin.x, s.y - q.origin.y); most = Math.max(most, Math.hypot(q.now[i * 3] - q.origin.x, q.now[i * 3 + 1] - q.origin.y) / d); }); return { size: least, text: 1, there: most > 0.05 }; }
    function morphState(p) { const m = morphOf(p); return m && m.active ? { size: m.progress, text: m.contentOpacity, there: m.progress > 0.05 } : { size: 0, text: 0, there: false }; }
    property var log: []
    FrameAnimation { id: film; property var state; property real at; onTriggered: { at += frameTime; const s = state(); t.log.push([at, s.size, s.text, s.there]); } } // Its own clock: a busy machine drops frames for all alike
    function run(state, act) { log = []; film.state = state; film.at = 0; film.running = true; act(); wait(1000); film.running = false; }
    function measure(state, open, close) {
        const a = [], b = [];
        for (let k = 0; k < 3; k++) { run(state, open); a.push((log.find(l => l[1] >= 0.95 && l[2] >= 0.95) ?? [9])[0]); run(state, close); b.push((log.find(l => !l[3]) ?? [9])[0]); }
        return [a, b].map(l => l.sort((x, y) => x - y)[1]);
    }
    readonly property var all: [
        { tag: "pop-up button", state: () => menuState(pop.menu), open: () => mouseClick(pop), close: () => pop.menu.close(), isOpen: () => pop.isOpen ?? pop.menu.isOpen },
        { tag: "menu button", state: () => menuState(below.menu), open: () => mouseClick(below), close: () => below.menu.close(), isOpen: () => below.menu.isOpen },
        { tag: "context menu", state: () => menuState(ctx.menu), open: () => ctx.menu.openAt(ctx, 60, 60), close: () => ctx.menu.close(), isOpen: () => ctx.menu.isOpen },
        { tag: "quick actions", state: () => qaState(qa), open: () => qa.open(), close: () => qa.close(), isOpen: () => qa.isOpen },
        { tag: "ring of actions", state: () => qaState(ring), open: () => ring.openAt(Qt.point(650, 250)), close: () => ring.close(), isOpen: () => ring.isOpen }]
    property var usual: null // Of the alert
    function initTestCase() { Theme.backdrop = scene; wait(500); usual = measure(() => morphState(alert), () => alert.present(), () => alert.dismiss()); }
    function cleanup() { Theme.slow = Theme.springPace = Theme.springBounce = 1; }
    function test_asFastAsAnAlert_data() { return all; }
    function test_asFastAsAnAlert(d) {
        const [open, close] = measure(d.state, d.open, d.close); console.log(d.tag, Math.round(open * 1000), Math.round(close * 1000), "alert", usual.map(v => Math.round(v * 1000)));
        verify(open < usual[0] * 1.3 + 0.017, `opens in ${open}, an alert in ${usual[0]}`); verify(open > 0.08, "it is still a movement"); verify(close <= open + 0.017, `closes in ${close}, opens in ${open}`);
    }
    function test_turnedRound_data() { return all; }
    function test_turnedRound(d) { // Again and again in the middle of the way
        Theme.springBounce = 1.45;
        for (const pause of [30, 60, 90, 130]) for (let i = 0; i < 3; i++) { d.open(); wait(pause); verify(d.isOpen()); d.close(); wait(pause); verify(!d.isOpen()); }
        d.open(); wait(900); let s = d.state(); verify(s.there && s.size > 0.98 && s.text > 0.98, `${s.size} ${s.text}`);
        d.close(); wait(900); s = d.state(); verify(!s.there && s.size === 0, `${s.size}`);
    }
}
