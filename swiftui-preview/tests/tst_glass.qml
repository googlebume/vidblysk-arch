import QtQuick
import QtTest
import "../kit"

TestCase {
    id: tc
    name: "Glass"; when: windowShown; width: 700; height: 460; visible: true
    property int taps: 0
    Rectangle { id: back; anchors.fill: parent; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#ff7a3c" } GradientStop { position: 1; color: "#3c5cff" } } }
    Rectangle { id: plainScene; x: 560; y: 10; width: 130; height: 90
        SGlass { id: pane; parent: tc; x: 580; y: 25; width: 90; height: 60; backdrop: plainScene } }
    SGlassContainer {
        id: box; anchors.fill: parent; backdrop: back; spacing: 24
        SGlassShape { id: a; x: 40; y: 40; width: 60; height: 60; draggable: true; interactive: true; onClicked: tc.taps++ }
        SGlassShape { id: b; x: 112; y: 40; width: 60; height: 60 }
        SGlassShape { id: c; x: 300; y: 40; width: 60; height: 60; morphsFrom: d; shown: false }
        SGlassShape { id: d; x: 400; y: 40; width: 60; height: 60 }
        SGlassShape { id: u1; x: 40; y: 200; width: 50; height: 50; unionID: "u" }
        SGlassShape { id: u2; x: 90; y: 200; width: 50; height: 50; unionID: "u" }
    }
    SMaterial { id: mat; x: 500; y: 120; width: 160; height: 120; backdrop: back
        SGlassVibrancy { id: vib; x: 10; y: 10; surface: mat; SText { text: "████"; font.pixelSize: 30 } } }
    SToolbar { id: bar; x: 10; y: 320; width: 680; title: "T"; backdrop: back
        SToolbarItem { itemId: "one"; icon: "reply"; text: "One" } SToolbarItem { itemId: "two"; icon: "forward"; text: "Two" } SToolbarItem { itemId: "three"; icon: "star"; text: "Three"; toggled: true } }
    SControlGroup { id: group; x: 60; y: 390; controlSize: "large"; items: [{ icon: "star", text: "A" }, { icon: "star", text: "B", checked: true }, { icon: "star", text: "C" }] }
    function every(item, test) { if (test(item)) return [item]; let all = []; for (const c of item.children) all = all.concat(every(c, test)); return all; }
    /** The plate with its round corners lies inside the outline, the ends where nobody pulls stand still */
    function inHull(button, note) {
        const p = button.plate, h = button.hull, w = p.width, t = p.height, c = Math.min(p.radius, w / 2, t / 2), k = c * 0.2929;
        const own = [p.topLeftRadius, p.topRightRadius, p.bottomRightRadius, p.bottomLeftRadius].map(r => Math.min(r, w / 2, t / 2) * 0.2929);
        for (const [x, y] of [[w / 2, 0], [w / 2, t], [0, t / 2], [w, t / 2], [own[0], own[0]], [w - own[1], own[1]], [w - own[2], t - own[2]], [own[3], t - own[3]]]) {
            const at = p.mapToItem(h, x, y), d = h.outlineAt(at.x, at.y);
            verify(d < 0.3, `${note}: ${x},${y} is ${d} px outside`);
        }
    }
    function pullAll(buttons, name, step) {
        for (let i = 0; i < buttons.length; i++) for (const [dx, dy] of [[60, 0], [-60, 0], [0, 60], [0, -60], [300, -200], [-300, 200]]) {
            const b = buttons[i], h = b.hull, note = `${name} ${i} ${dx},${dy}`; verify(h, note); let out = 0;
            const look = () => {
                inHull(b, note);
                for (const g of h.bulges) if (g) { // The other end
                    if (i > 0) verify(g.box.x > -0.5, note + ": the left end moved"); if (i < buttons.length - 1) verify(g.box.x + g.box.width < h.width + 0.5, note + ": the right end moved");
                    out = Math.max(out, g.out);
                }
            };
            mousePress(b, b.width / 2, b.height / 2);
            for (let s = 1; s <= 6; s++) { mouseMove(b, b.width / 2 + dx * s / 6, b.height / 2 + dy * s / 6); wait(16); look(); }
            for (let s = 0; s < 8; s++) { wait(16); look(); }
            if (i !== 1 || Math.abs(dy) > 0 && dx === 0) verify(out > 0.5, note + ": the outline goes along");
            mouseRelease(b, b.width / 2 + dx, b.height / 2 + dy);
            for (let s = 0; s < 14; s++) { wait(16); look(); }
            tryVerify(() => !h.pulled, 2500, note + ": rests");
        }
    }
    function test_readable() { // Theme.label on glass over any scene, 4.5:1
        for (const dark of [true, false]) for (const size of [60, 28]) for (const c of ["#000000", "#ffffff", "#ff3b30", "#0a84ff", "#ffd60a", "#30d158", "#808080", "#1c2a63"]) {
            Theme.dark = dark; plainScene.color = c; pane.height = size; wait(60);
            const a = Theme.luminance(grabImage(tc).pixel(625, 25 + size / 2)) + 0.05, b = Theme.luminance(Theme.label) + 0.05, k = Math.max(a, b) / Math.min(a, b);
            verify(k >= 4.5, `${dark ? "dark" : "light"} ${c} ${size}: ${k.toFixed(2)}`);
        }
        Theme.dark = true;
    }
    function test_hullToolbar() { const all = every(bar, c => c instanceof SToolbarButton && c.visible); compare(all.length, 3); verify(all[0].hull === all[2].hull); pullAll(all, "bar"); }
    function test_hullToolbarPlain() { bar.backdrop = null; pullAll(every(bar, c => c instanceof SToolbarButton && c.visible).slice(0, 3), "plain"); bar.backdrop = back; }
    function test_hullGroup() { const all = every(group, c => c instanceof SControl && c.hull && c.visible); compare(all.length, 3); pullAll(all, "group"); }
    function test_hullStill() {
        const b = every(bar, c => c instanceof SToolbarButton)[0];
        for (const off of ["liquid", "reduceMotion"]) { Theme[off] = off === "reduceMotion"; mousePress(b); mouseMove(b, 90, 0); wait(150); verify(!b.hull.pulled, off); mouseRelease(b, 90, 0); Theme[off] = off !== "reduceMotion"; wait(300); }
    }
    function init() { taps = 0; a.x = 40; a.y = 40; box.spacing = 24; c.shown = false; Theme.dark = true; Theme.reduceTransparency = false; Theme.increaseContrast = false; wait(700); }
    function same(p, q) { return Math.abs(p.r - q.r) + Math.abs(p.g - q.g) + Math.abs(p.b - q.b) < 0.02; }

    function test_drops() { // The gap of 12 px is filled when the spacing is larger
        let pic = grabImage(tc); const joined = pic.pixel(106, 70);
        box.spacing = 0; wait(100); const apart = grabImage(tc).pixel(106, 70); verify(!same(joined, apart));
        verify(same(apart, grabImage(tc).pixel(106, 70)));
    }
    function test_neckTears() { // Joined at `spacing`, torn at 1.6 of it, then everything rests
        const has = () => box.joined[Math.min(a.index, b.index) + "-" + Math.max(a.index, b.index)] === true;
        a.x = 40; a.y = 40; tryVerify(has, 1000, "Joined at the start"); a.x = 16; wait(60); verify(has(), "36 px of 24: still holds, it is under 38.4"); a.x = 4; wait(60); verify(!has(), "Torn"); verify(Math.abs(a.flow[0]) + Math.abs(a.flow[2]) > 0.05, "The end jumps back");
        a.x = 20; wait(60); verify(!has(), "It does not join again at once"); a.x = 40; wait(60); verify(has(), "Joined again"); tryVerify(() => !box.moving, 4000); compare(a.flow, [0, 0, 0, 0]);
    }
    function test_pullsNeighbour() {
        a.draggable = false; mousePress(a); mouseMove(a, 80, 30); wait(250); verify(a.area.x + a.area.width > 108, "Goes after the pointer"); verify(a.area.x > 30, "The far side stays"); verify(Math.abs(b.edges[4]) > 0.3, "Draws the neighbour"); mouseRelease(a, 80, 30);
        tryVerify(() => !box.moving, 4000); compare(Math.round(a.area.width), Math.round(60 - a.thin * 2)); a.draggable = true;
    }
    function test_press() { mousePress(a); verify(a.down); tryVerify(() => a.swell > 0.5); mouseRelease(a); compare(taps, 1); tryVerify(() => Math.abs(a.swell) < 0.01, 2000); }
    function test_keyboard() { a.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Space); compare(taps, 1); verify(a.focusVisible); }
    function test_disabled() { a.enabled = false; mouseClick(a); compare(taps, 0); a.enabled = Qt.binding(() => a.shown); }
    function test_dragIsNoTap() {
        mousePress(tc, 70, 70); for (let i = 1; i <= 10; i++) { mouseMove(tc, 70 + i * 12, 70 + i * 6); wait(16); }
        compare(Math.round(a.x), 160); compare(Math.round(a.y), 100); wait(150); mouseRelease(tc, 190, 130); compare(taps, 0); wait(300); compare(Math.round(a.x), 160);
    }
    function test_throwStops() { mousePress(tc, 70, 70); for (let i = 1; i <= 6; i++) { mouseMove(tc, 70 - i * 15, 70); wait(8); } mouseRelease(tc, -20, 70); wait(1200); compare(Math.round(a.x), 0); }
    function test_morph() {
        compare(c.drawn, false); c.shown = true; wait(90);
        verify(c.area.x > 300 && c.area.x < 400, "On the way from the source"); c.shown = false; wait(60); c.shown = true; // Turned around on the way
        tryVerify(() => Math.abs(c.area.x - 300) < 0.5, 3000); compare(box.pieces.length, 5);
    }
    function test_union() { const u = box.pieces.find(p => p.box[1] === 200); compare(u.box, [40, 200, 140, 250]); compare(box.pieces.length, 4); }
    function test_solid() {
        const was = grabImage(tc).pixel(430, 70);
        Theme.reduceTransparency = true; wait(100); const p = grabImage(tc).pixel(430, 70); verify(same(p, Theme.raisedBg), `${p}`);
        verify(mat.solid); Theme.reduceTransparency = false; wait(200); verify(same(grabImage(tc).pixel(430, 70), was), "The glass comes back");
    }
    function test_vibrancy() {
        const s = i => { vib.level = i; wait(60); return grabImage(tc).pixel(530, 150); };
        const lum = c => c.r + c.g + c.b, one = lum(s("primary")), two = lum(s("secondary")), three = lum(s("tertiary")), four = lum(s("quaternary"));
        verify(one > two && two > three && three > four, [one, two, three, four].join());
    }
}
