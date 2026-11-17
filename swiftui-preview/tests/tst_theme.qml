import QtQuick
import QtTest
import "../kit"

/** What a settings page may change. The defaults are the look of the kit, so they are written down here */
TestCase {
    id: t
    name: "Theme"; when: windowShown; width: 400; height: 300; visible: true
    Rectangle { id: back; anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: "teal" } GradientStop { position: 1; color: "orange" } } }
    SButton { id: b; x: 60; y: 60; text: "Button"; controlSize: "large"; buttonStyle: "borderedProminent" }
    SGlass { id: g; x: 60; y: 140; width: 160; height: 60; radius: 20; backdrop: back }
    SSpring { id: s; dampingFraction: 0.6 }
    SSpringValue { id: v; response: 0.3; dampingFraction: 0.6 }
    SGlassField { id: field; x: 200; y: 20; width: 180; height: 50; backdrop: back; pieces: [{ box: [0, 0, 60, 40], radius: 12 }] }
    SGlassMorph { id: morph; anchors.fill: parent; sourceRect: Qt.rect(10, 10, 40, 20); panel: Qt.rect(200, 160, 160, 100); backdrop: back }
    SSheetMotion { id: thrown; response: 0.3; dampingFraction: 0.5 }
    // Without a backdrop, over stripes. The compositor blurs them in a real shell
    Item {
        id: bare
        anchors.fill: parent; visible: false
        Row { Repeater { model: 20; Rectangle { required property int index; width: 20; height: 300; color: index % 2 ? "#e08030" : "#3070c0" } } }
        SGlass { id: plate; x: 20; y: 20; width: 120; height: 60; radius: 20 }
        SGlass { id: stained; x: 160; y: 20; width: 120; height: 60; radius: 20; tint: "#bf5af2" }
        SGlassField { id: two; x: 20; y: 100; width: 180; height: 60; melt: 40; pieces: [{ box: [0, 0, 80, 60], radius: 20 }, { box: [90, 0, 180, 60], radius: 20 }] }
        SButton { id: source; x: 20; y: 200; text: "Open" }
    }
    SMenu { id: menu; items: [{ text: "One" }, { text: "Two" }, { text: "Three" }] }
    SPopover { id: popover; source: source; arrowEdge: "trailing"; Item { width: 120; height: 60 } }
    SAlert { id: alert; title: "Title"; dims: false }
    SSheet { id: sheet; dims: false; Item { width: 200; height: 80 } }
    SPicker { id: pick; options: ["A", "B"]; selection: "A"; pickerStyle: "menu"; opaque: true }
    function test_opaque() { // Over the content of its own window nothing may show through, whatever Theme.glassFill is
        Theme.glassFill = 0.4; bare.visible = true; plate.visible = stained.visible = two.visible = false; const plain = Theme.raisedBg, left = (width - 280) / 2;
        menu.opaque = popover.opaque = alert.opaque = sheet.opaque = plate.opaque = true;
        menu.open(source, "pointer"); const m = menu.panelAt(0); even(() => [50, 70, 90].map(x => [x, m.y + m.height - 3]), plain, 1, "menu"); menu.close(); tryVerify(() => !m.visible, 9000);
        popover.present(); const c = popover.card; even(() => [[c.x + c.width * 0.3, c.y + c.height * 0.3], [c.x + c.width * 0.7, c.y + c.height * 0.8]], plain, 1, "popover"); popover.dismiss(); tryVerify(() => !popover.visible, 9000);
        alert.present(); even(() => [[left + 9, 150], [left + 270, 150]], plain, 1, "alert"); alert.dismiss(); tryVerify(() => !alert.visible, 9000);
        sheet.present(); even(() => [[190, 60], [210, 60]], sheet.backgroundColor, 1, "sheet");
        menu.opaque = popover.opaque = alert.opaque = sheet.opaque = false; compare(alert.dense, false);
        alert.present(); compare(alert.dense, true, "Over another one"); alert.dismiss(); sheet.dismiss(); tryVerify(() => !sheet.visible && !alert.visible, 9000);
        plate.visible = true; even(() => [[50, 50], [70, 50]], plain, 1, "SGlass"); plate.opaque = false;
        const found = [], look = i => { if (i.title !== undefined && i.buttonStyle !== undefined && i.opaque !== undefined) found.push(i.opaque); for (const k of i.children) look(k); }; look(pick); compare(found, [true]);
    }
    function cleanup() {
        plate.visible = stained.visible = two.visible = true;
        menu.close(); popover.dismiss(); alert.dismiss(); bare.visible = false; field.visible = true; morph.shown = false; Theme.backdrop = null; Theme.dark = true; Theme.glassFill = 0.94; Theme.reduceTransparency = false;
        Theme.customAccent = "transparent"; Theme.glassBend = Theme.glassBlur = Theme.glassRim = 1;
        Theme.radiusScale = Theme.springPace = Theme.springBounce = Theme.pressSwell = Theme.pressStretch = Theme.pressBounce = 1;
    }
    function test_defaults() {
        compare(Theme.accent, Theme.blue); compare(Theme.radius.control, 8); compare(Theme.metrics("regular").radius, 8);
        fuzzyCompare(s.zeta, 0.6, 1e-6); fuzzyCompare(s.pace, 0.35, 1e-6); fuzzyCompare(v.damping, 0.6, 1e-6); fuzzyCompare(v.pace, 0.3, 1e-6);
        compare(g.bend, 26); fuzzyCompare(g.rim, 0.62, 1e-6);
    }
    function test_accent() { Theme.customAccent = "#123456"; compare(Theme.accent, "#123456"); compare(b.mainColor, "#123456"); }
    function test_radius() { Theme.radiusScale = 0.5; compare(Theme.radius.sheet, 10); compare(b.radius, 8.5); }
    function test_springs() {
        Theme.springPace = 2; fuzzyCompare(s.pace, 0.7, 1e-6); fuzzyCompare(v.pace, 0.6, 1e-6);
        Theme.springBounce = 0; compare(s.zeta, 1); compare(v.damping, 1); Theme.springBounce = 9; fuzzyCompare(s.zeta, 0.15, 1e-6);
    }
    function test_glass() { Theme.glassBend = 0; compare(g.bend, 0); Theme.glassRim = 0.5; fuzzyCompare(g.rim, 0.31, 1e-6); Theme.glassBlur = 0; wait(60); }
    function test_field() {
        const glass = Array.from(field.children).find(c => c.boxes !== undefined);
        compare(glass.bend, 26); fuzzyCompare(glass.rim, 0.62, 1e-6);
        Theme.glassBend = 0.5; compare(glass.bend, 13); Theme.glassRim = 0.5; fuzzyCompare(glass.rim, 0.31, 1e-6);
        const under = Array.from(field.children).find(c => c.sharp !== undefined && c.area !== undefined); compare(under.blurRadius, 14); Theme.glassBlur = 2; compare(under.blurRadius, 28);
    }
    property real clock: 0 // As the springs count it: a busy machine draws few frames, its long ones are cut
    FrameAnimation { running: true; onTriggered: t.clock += Math.min(frameTime, 0.05) }
    property real far: 0
    Connections { target: morph; function onBodyChanged(): void { t.far = Math.max(t.far, morph.body.x + morph.body.width - 360); } }
    Connections { target: thrown; function onValueChanged(): void { t.far = Math.max(t.far, thrown.value - 100); } }
    function opens(): var { // How long the drop needs, and how far it goes too far
        const start = clock; morph.shown = true; far = 0; tryVerify(() => !morph.running, 20000);
        const result = [clock - start, far]; morph.shown = false; tryVerify(() => !morph.active, 20000); return result;
    }
    function test_morph() {
        const usual = opens(); verify(usual[1] > 1, usual[1]);
        Theme.springBounce = 0; verify(opens()[1] < 0.6); Theme.springBounce = 1; Theme.springPace = 3; const slow = opens(); verify(slow[0] > usual[0] * 1.4, slow[0] + " " + usual[0]);
    }
    function flies(): var { const start = clock; thrown.snap(0); far = 0; thrown.animateTo(100); tryVerify(() => !thrown.running, 20000); return [clock - start, far]; }
    function test_thrown() {
        const usual = flies(); verify(usual[1] > 8); Theme.springBounce = 0; verify(flies()[1] < 0.5); Theme.springBounce = 1;
        Theme.springPace = 3; const slow = flies(); verify(slow[0] > usual[0] * 1.5, slow[0] + " " + usual[0]);
    }

    readonly property var stripes: [Qt.color("#3070c0"), Qt.color("#e08030")]
    /** Both stripes seen through a fill of this opacity, nothing else: no shadow, no second layer. Asks until the last movement is over */
    function even(places: var, color: color, fill: real, name: string): void {
        let wrong = "";
        for (let tries = 0; tries < 60; tries++) {
            const image = grabImage(t); wrong = "";
            for (const p of places().map(p => p.map(v => Math.round(v)))) {
                const under = stripes[Math.floor(p[0] / 20) % 2], seen = image.pixel(p[0], p[1]);
                for (const c of ["r", "g", "b"]) { const right = color[c] * fill + under[c] * (1 - fill); if (!(Math.abs(seen[c] - right) < 0.012)) wrong = `${name} ${p} ${c}: ${seen[c]}, not ${right}`; }
            }
            if (wrong === "") return;
            wait(150);
        }
        verify(false, wrong);
    }
    function test_fill_data() { return [{ tag: "default dark", fill: 0.94, dark: true }, { tag: "default light", fill: 0.94, dark: false }, { tag: "0.4 dark", fill: 0.4, dark: true }, { tag: "0.4 light", fill: 0.4, dark: false }, { tag: "solid", fill: 0.4, dark: true, solid: true }]; }
    function test_fill(row) {
        Theme.dark = row.dark; Theme.glassFill = row.fill; Theme.reduceTransparency = row.solid === true; bare.visible = true; wait(80);
        const usual = row.fill === 0.94, thick = usual || row.solid ? 1 : row.fill, thin = row.solid ? 1 : row.fill, plain = Theme.raisedBg;
        if (!usual) even(() => [[50, 50], [70, 50], [90, 30], [110, 70]], plain, thin, "SGlass"); // At 0.94 the shadow shines through a little, as it always did
        even(() => [[190, 50], [210, 50], [250, 65]], "#bf5af2", row.solid || usual ? 1 : row.fill, "tint");
        even(() => [[50, 130], [70, 130], [90, 130], [104, 130], [110, 130], [130, 130], [150, 130]], plain, thick, "field and its neck");
        plate.visible = stained.visible = two.visible = false; // Their shadows would lie under the next ones
        menu.open(source, "pointer"); const m = menu.panelAt(0); even(() => [50, 70, 90].map(x => [x, m.y + m.height - 3]), plain, thick, "menu");
        menu.close(); tryVerify(() => !m.visible, 9000);
        popover.present(); const c = popover.card, at = (x, y) => [Math.round((c.x + c.width * x) / 10) * 10 + 5, c.y + c.height * y];
        even(() => [at(0.3, 0.3), at(0.5, 0.5), at(0.7, 0.8), at(0.85, 0.5)], plain, thick, "popover"); popover.dismiss(); tryVerify(() => !popover.visible, 9000);
        alert.present(); const left = (width - 280) / 2; even(() => [[left + 9, 150], [left + 270, 150], [left + 200, 80]], plain, thick, "alert"); alert.dismiss(); tryVerify(() => !alert.visible, 9000);
    }
    function grown(): real { mousePress(b); mouseMove(b, b.width / 2 + 40, b.height / 2); wait(350); const w = b.mapToItem(t, b.width, 0).x - b.mapToItem(t, 0, 0).x - b.width; return w; }
    function test_press() {
        const usual = grown(); mouseRelease(b); tryVerify(() => b.transform.length === 0, 3000); verify(usual > 5, usual);
        Theme.pressStretch = Theme.pressSwell = 0; const none = grown(); verify(Math.abs(none) < 0.5, none); mouseRelease(b); tryVerify(() => b.transform.length === 0, 3000);
    }
    function test_pressBounce() { // Without it the control comes back and stays
        Theme.pressBounce = 0; grown(); mouseRelease(b, b.width / 2 + 40, b.height / 2); let least = 9;
        for (let i = 0; i < 40; i++) { wait(16); least = Math.min(least, b.mapToItem(t, b.width, 0).x - b.x - b.width); }
        verify(least > -0.6, least);
    }
}
