import QtQuick
import QtTest
import "../kit"

/** Contrast of destructive commands on glass, from rendered pixels: over five scenes, in both themes, at rest, highlighted, pressed. */
TestCase {
    id: tc
    name: "Danger"; when: windowShown; width: 460; height: 420; visible: true
    property real lowest: 99
    property string where: ""
    property bool strict: true
    readonly property var scenes: ({ red: "#ff2d20", pink: "#ff2d6f", orange: "#ff9500", white: "#ffffff", black: "#000000" })
    Rectangle { id: scene; anchors.fill: parent }
    SMenuButton { id: button; x: 20; y: 10; text: "Menu"; items: [{ text: "Share", icon: "ios_share", items: [{ text: "Mail" }, { text: "Erase", icon: "delete", role: "destructive" }] }, { text: "Erase", icon: "delete", role: "destructive" }, { text: "Last" }] }
    SQuickActions { id: quick; x: 200; y: 200; items: [{ icon: "star", text: "A" }, { icon: "delete", text: "Erase", role: "destructive" }, { icon: "star", text: "C" }] }
    property string which: "info"
    SMenuButton { id: colored; x: 120; y: 10; text: "Do"; items: [{ text: "Plain" }, { text: "Doing", icon: "edit", intent: tc.which }] }
    SQuickActions { id: acts; x: 60; y: 200; items: [{ icon: "star", text: "A" }, { icon: "edit", text: "Doing", intent: tc.which }, { icon: "star", text: "C" }] }
    SDock { id: dock; anchors.bottom: parent.bottom; width: parent.width; height: implicitHeight; iconSize: 40; items: [{ id: "a", name: "A", icon: "star", colors: [Theme.blue, Theme.blue] }]
        menu: () => [{ text: "Open" }, { text: "Erase", icon: "delete", role: "destructive" }] }

    function lum(image, x, y) { const f = v => { v /= 255; return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }; return 0.2126 * f(image.red(x, y)) + 0.7152 * f(image.green(x, y)) + 0.0722 * f(image.blue(x, y)); }
    function find(item, test) { if (test(item)) return item; for (const c of item.children) { const f = find(c, test); if (f) return f; } return null; }
    /** With the ink hidden the background is read, the worst pixel of it counts. The ink is the pixel furthest from it. */
    function measure(ink, box, name) {
        const p = box.mapToItem(null, 0, 0), a = Qt.rect(Math.round(p.x) + 4, Math.round(p.y) + 3, Math.round(box.width) - 8, Math.round(box.height) - 6);
        const full = grabImage(tc.parent), was = ink.opacity;
        ink.opacity = 0; const bare = grabImage(tc.parent); ink.opacity = was;
        let light = -1, dark = 2, best = null, far = 0;
        for (let y = a.y; y < a.y + a.height; y++) for (let x = a.x; x < a.x + a.width; x++) {
            const b = lum(bare, x, y), t = lum(full, x, y);
            light = Math.max(light, b); dark = Math.min(dark, b);
            if (Math.abs(t - b) > far) { far = Math.abs(t - b); best = [t, b, full.red(x, y), full.green(x, y), full.blue(x, y)]; }
        }
        verify(best !== null, name + ": no ink");
        const worst = best[0] > best[1] ? (best[0] + 0.05) / (light + 0.05) : (dark + 0.05) / (best[0] + 0.05);
        console.log(name, worst.toFixed(2), "ink", best.slice(2).join(","));
        if (worst < lowest) { lowest = worst; where = name; }
        if (strict) verify(worst >= 4.5, `${name}: ${worst.toFixed(2)}`);
        return best;
    }
    function red(best) { verify(best[2] > best[3] * 1.25 && best[2] > best[4] * 1.25, "still red: " + best.slice(2)); }
    function test_danger_data() {
        const rows = [];
        for (const dark of [true, false]) for (const s in scenes) rows.push({ tag: (dark ? "dark " : "light ") + s, dark, color: scenes[s] });
        for (const dark of [true, false]) rows.push({ tag: (dark ? "dark" : "light") + " contrast", dark, color: scenes.red, contrast: true });
        return rows;
    }
    function rest(menu) { wait(60); tryVerify(() => !menu.panelAt(0).glass.moving, 5000); wait(120); }
    function row(menu, level) { return find(menu.panelAt(level), i => i.danger === true); }
    function test_danger(data) {
        Theme.dark = data.dark; Theme.increaseContrast = data.contrast === true; Theme.backdrop = scene; scene.color = data.color;
        const m = button.menu, s = m.surface;
        mouseMove(tc, 455, 5); m.open(button); rest(m);
        const erase = row(m, 0); red(measure(erase, erase, data.tag + " menu"));
        m.select(0, 1); wait(350); measure(erase, erase, data.tag + " menu keys");
        const p = erase.mapToItem(s, 40, 12); mouseMove(s, p.x - 3, p.y); mouseMove(s, p.x, p.y); wait(350); measure(erase, erase, data.tag + " menu pointer");
        mousePress(s, p.x, p.y); wait(250); measure(erase, erase, data.tag + " menu press"); mouseMove(s, 455, 5); mouseRelease(s, 455, 5); wait(300);
        m.close(); wait(300); m.open(button); wait(100); m.select(0, 0); m.openSubmenu(0, false); rest(m);
        const sub = row(m, 1); red(measure(sub, sub, data.tag + " submenu")); m.select(1, 1); wait(350); measure(sub, sub, data.tag + " submenu keys");
        m.close(); wait(400);
        quick.open(); wait(700);
        const one = find(quick.surface, i => i.index === 1 && i.item?.role === "destructive"), icon = one.children[0];
        const disc = { width: 30, height: 30, mapToItem: (i, x, y) => one.mapToItem(i, x - 15, y - 15) };
        red(measure(icon, disc, data.tag + " action")); quick.step(1); quick.step(1); wait(500); measure(icon, disc, data.tag + " action keys");
        quick.close(); wait(500);
        mouseClick(dock, dock.restLeft + dock.tileOf("a").goal + 24, dock.height - 25, Qt.RightButton); rest(dock.menuItem);
        verify(dock.menuItem.isOpen); const f = dock.menuItem.panelAt(0).frame; verify(f.y + f.h <= dock.mapToItem(null, 0, dock.height - dock.panelHeight).y + 1, "above the Dock"); const last = row(dock.menuItem, 0); red(measure(last, last, data.tag + " dock")); dock.menuItem.select(0, 1); wait(350); measure(last, last, data.tag + " dock keys");
        dock.menuItem.close(); wait(400);
    }
    // The color of an action: only while it is pressed, and readable then
    function test_intent_data() { return test_danger_data().filter(d => /white|black|orange/.test(d.tag)); }
    function test_intent(data) {
        Theme.dark = data.dark; Theme.increaseContrast = false; Theme.backdrop = scene; scene.color = data.color;
        for (const intent of ["change", "create", "info"]) {
            const m = colored.menu, s = m.surface, name = `${data.tag} ${intent}`; which = intent; mouseMove(tc, 455, 5); m.open(colored); rest(m);
            const one = find(m.panelAt(0), i => i.intent === intent && i.line), p = one.mapToItem(s, 40, 12); mouseMove(s, p.x - 3, p.y); mouseMove(s, p.x, p.y); wait(300); compare(one.main, Theme.accent, "only when pressed");
            mousePress(s, p.x, p.y); wait(300); verify(one.told); compare(one.main, Theme.intentFill(intent)); measure(one, one, name + " press"); mouseMove(s, 455, 5); mouseRelease(s, 455, 5); m.close(); wait(700);
            acts.open(); wait(900); const icon = find(acts.surface, i => i.index === 1 && i.item?.intent === intent), at = acts.slots[1];
            mousePress(acts.surface, at.x, at.y); wait(450); const disc = { width: 30, height: 30, mapToItem: (i, x, y) => icon.mapToItem(i, x - 15, y - 15) };
            strict = false; const keep = [lowest, where]; lowest = 99; measure(icon.children[0], disc, name + " action"); const got = lowest; [lowest, where] = keep; strict = true; verify(got >= 3, `${name} action: ${got.toFixed(2)}`);
            mouseMove(acts.surface, 440, 400); mouseRelease(acts.surface, 440, 400); acts.close(); wait(700);
        }
    }
    function cleanupTestCase() { console.log("lowest contrast", lowest.toFixed(2), where); Theme.dark = true; Theme.increaseContrast = false; }
}
