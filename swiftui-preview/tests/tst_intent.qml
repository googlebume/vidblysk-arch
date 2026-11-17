import QtQuick
import QtTest
import "../kit"

/** The color of an action shows under a press, only then, and the label stays readable on it */
TestCase {
    id: t
    name: "Intent"; when: windowShown; width: 620; height: 200; visible: true
    Rectangle { id: back; anchors.fill: parent; color: Theme.windowBg }
    SToolbar { id: bar; width: 620; title: "T"
        SToolbarItem { itemId: "d"; icon: "delete"; text: "D"; intent: "destructive" } SToolbarItem { itemId: "e"; icon: "edit"; text: "E"; intent: "change" } SToolbarItem { itemId: "n"; icon: "bolt"; text: "N" } }
    Row { x: 20; y: 80; spacing: 12
        SButton { id: del; text: "Delete"; buttonRole: "destructive"; controlSize: "large" } SButton { id: change; text: "Change"; intent: "change"; controlSize: "large" }
        SButton { id: add; text: "Add"; intent: "create"; controlSize: "large" } SButton { id: send; text: "Send"; intent: "info"; controlSize: "large" } SButton { id: plain; text: "Plain"; controlSize: "large" } }
    SControlGroup { id: group; x: 20; y: 140; controlSize: "large"; items: [{ text: "Delete", role: "destructive" }, { text: "Change", intent: "change" }] }
    function every(i, f) { if (f(i)) return [i]; let a = []; for (const c of i.children) a = a.concat(every(c, f)); return a; }
    function init() { Theme.dark = true; Theme.liquid = true; Theme.increaseContrast = false; mouseMove(t, 610, 190); wait(400); }
    function cleanup() { init(); }
    function chroma(c) { return Math.max(c.r, c.g, c.b) - Math.min(c.r, c.g, c.b); }
    function ratio(a, b) { const x = Theme.luminance(a), y = Theme.luminance(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); }
    function around(b) { // The plate next to the label, where the light is strongest, and at the ends
        const pic = grabImage(t), at = b.mapToItem(t, 0, 0);
        return [[0.5, 0.2], [0.5, 0.8], [0.16, 0.5]].map(p => pic.pixel(Math.round(at.x + b.width * p[0]), Math.round(at.y + b.height * p[1])));
    }
    function hold(b) { mousePress(b, b.width / 2, b.height / 2); wait(280); const c = around(b); mouseRelease(b); return c; }

    function test_readable_data() { return [{ tag: "dark", dark: true, liquid: true }, { tag: "light", dark: false, liquid: true }, { tag: "dark still", dark: true, liquid: false }, { tag: "light still", dark: false, liquid: false }]; }
    function test_readable(d) {
        Theme.dark = d.dark; Theme.liquid = d.liquid; wait(250);
        const parts = every(group, c => c instanceof SControl && c.plate && c.visible);
        for (const b of [del, change, add, send, ...parts]) {
            const seen = hold(b), worst = Math.min(...seen.map(c => ratio(c, Theme.label)));
            verify(chroma(seen[0]) > 0.12, b.label + " has a color: " + chroma(seen[0])); verify(worst >= 4.5, `${b.label}: ${worst.toFixed(2)}`);
        }
        verify(chroma(hold(plain)[0]) < 0.06, "A usual button has none");
    }
    function test_onlyPressed() {
        verify(chroma(around(change)[0]) < 0.06); hold(change); tryVerify(() => change.transform.length === 0, 3000); mouseMove(t, 610, 190); wait(350); verify(chroma(around(change)[0]) < 0.06, "Gone after it");
    }
    function test_ink() { compare(del.ink, Theme.destructive); mousePress(del); compare(del.ink, Theme.label); mouseRelease(del); }
    function test_toolbar() {
        const [d, e, n] = every(bar, c => c instanceof SToolbarButton && c.visible); compare(d.pressColor, Theme.red); compare(e.pressColor, Theme.yellow); compare(n.pressColor.a, 0);
        for (const b of [d, e]) { const seen = hold(b); verify(chroma(seen[0]) > 0.12); verify(ratio(seen[0], Theme.label) >= 3, ratio(seen[0], Theme.label)); wait(200); }
    }
    function test_prominent() { change.isDefault = true; compare(change.pressColor.a, 0); change.isDefault = false; }
}
