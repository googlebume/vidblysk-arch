import QtQuick
import QtTest
import "../kit"

/** The color of an action in lists, sidebars, fields and forms: only under a press, readable. The base is in tst_intent.qml */
TestCase {
    id: t
    name: "IntentParts"; when: windowShown; width: 640; height: 320; visible: true
    Rectangle { id: back; anchors.fill: parent; color: Theme.windowBg }
    SList { id: list; x: 10; y: 10; width: 300; height: 120; listStyle: "plain"; sections: [{ id: "a", rows: [{ id: "r", title: "Row" }, { id: "s", title: "Other" }] }]
        swipeActions: () => ({ trailing: [{ id: "d", text: "Delete", icon: "delete", role: "destructive" }, { id: "e", text: "Edit", icon: "edit", intent: "change" }, { id: "n", text: "New", icon: "add", intent: "create" }, { id: "i", text: "Send", icon: "send", intent: "info" }] }) }
    SSidebar { id: side; x: 330; y: 10; width: 200; height: 200; sections: [{ title: "One", items: [{ value: "a", text: "A" }], actions: [{ icon: "add", text: "Add", intent: "create", action: () => {} }, { icon: "more_horiz", text: "More", action: () => {} }] }] }
    STextField { id: send; x: 10; y: 230; width: 200; text: "abc"; borderShape: "capsule"; submitButton: true; submitLabel: "send"; clearButton: true }
    QtObject { id: form; property bool isValid: true; property bool working: false; property var missing: []; function submit() {} function reveal() {} }
    SFormActions { id: actions; x: 10; y: 270; width: 400; form: form; text: "Save"; buttonStyle: "bordered" }
    function every(i, f) { if (f(i)) return [i]; let a = []; for (const c of i.children) a = a.concat(every(c, f)); return a; }
    function named(root, label) { const b = every(root, c => c instanceof SControl && c.label === label && c.visible)[0]; verify(b, label); return b; }
    function chroma(c) { return Math.max(c.r, c.g, c.b) - Math.min(c.r, c.g, c.b); }
    function ratio(a, b) { const x = Theme.luminance(a), y = Theme.luminance(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); }
    function hold(b, spots) {
        mousePress(b, b.width / 2, b.height / 2); wait(280);
        const pic = grabImage(t), at = b.plate.mapToItem(t, 0, 0), seen = spots.map(p => pic.pixel(Math.round(at.x + b.plate.width * p[0]), Math.round(at.y + b.plate.height * p[1])));
        mouseMove(b, -200, 100); mouseRelease(b, -200, 100); return seen; // Outside: no click
    }
    function init() { Theme.dark = true; Theme.reduceMotion = false; wait(300); }
    function cleanup() { init(); }
    function test_parts_data() { return [{ tag: "dark", dark: true }, { tag: "light", dark: false }]; }
    function test_parts(d) {
        Theme.dark = d.dark; wait(250);
        for (const [label, intent] of [["Delete", "destructive"], ["Edit", "change"], ["New", "create"], ["Send", "info"]]) {
            const y = 14; mousePress(list, 280, y); for (let x = 270; x > 60; x -= 10) mouseMove(list, x, y, 8); mouseMove(list, 60, y, 150); mouseRelease(list, 60, y); tryVerify(() => Math.abs(list.swipeX + 232) < 1);
            const b = named(list, label); compare(b.intent, intent); const seen = hold(b, [[0.1, 0.5], [0.9, 0.5], [0.5, 0.12]]);
            for (const c of seen) { verify(chroma(c) > 0.12, label); verify(ratio(c, b.ink) >= 4.5, `${label}: ${ratio(c, b.ink).toFixed(2)}`); }
            list.closeSwipe(); tryCompare(list, "swipedKey", "");
        }
        mouseMove(side, 100, 20); wait(250);
        const add = named(side, "Add"), more = named(side, "More"), a = hold(add, [[0.1, 0.5], [0.5, 0.1]]); verify(chroma(a[0]) > 0.1, "add " + chroma(a[0])); for (const c of a) verify(ratio(c, Theme.label) >= 3); mouseMove(side, 100, 20); wait(250); verify(chroma(hold(more, [[0.1, 0.5]])[0]) < 0.06);
        const go = named(send, "Надіслати"), s = hold(go, [[0.12, 0.5], [0.5, 0.1]]); verify(chroma(s[0]) > 0.1); for (const c of s) verify(ratio(c, Theme.label) >= 3); verify(chroma(hold(named(send, "Очистити"), [[0.08, 0.5]])[0]) < 0.06, "clear has none");
        const save = actions.button, f = hold(save, [[0.5, 0.15], [0.1, 0.5]]); compare(save.intent, "create"); for (const c of f) { verify(chroma(c) > 0.1); verify(ratio(c, Theme.label) >= 4.5, ratio(c, Theme.label)); }
    }
}
