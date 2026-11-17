import QtQuick
import QtTest
import "../kit"
import "../kit/SShapeMath.js" as M

TestCase {
    id: test
    name: "Shapes"; when: windowShown; width: 700; height: 500; visible: true
    readonly property string shots: "/tmp/swiftui-preview/charts/"
    Rectangle { anchors.fill: parent; color: "#000000" }
    SRoundedRectangle { id: round; x: 10; y: 10; width: 100; height: 100; cornerRadius: 30; fill: "#ff0000"; MouseArea { anchors.fill: parent; containmentMask: round.containmentMask; onClicked: test.hits++ } }
    SContainerRelativeShape { id: near; parent: round; anchors.fill: parent; anchors.margins: 10; fill: "#00ff00"; visible: false }
    SRectangle { id: trimmed; x: 120; y: 10; width: 100; height: 100; strokeWidth: 4; strokeColor: "#ffffff" }
    SRectangle { id: twoTone; x: 230; y: 10; width: 100; height: 40; gradient: SShapeGradient { startPoint: Qt.point(0, 0); endPoint: Qt.point(1, 0); stops: [[0, "#ff0000"], [0.5, "#ff0000"], [0.5, "#0000ff"], [1, "#0000ff"]] } }
    SCircle { id: turn; x: 230; y: 60; width: 60; height: 60; gradient: SShapeGradient { type: "angular"; stops: [[0, "#ff0000"], [0.25, "#ff0000"], [0.25, "#00ff00"], [1, "#00ff00"]] } }
    SVisualEffect { id: fx; x: 340; y: 10; width: 60; height: 60; Rectangle { anchors.fill: parent; color: "#804020" } }
    Item { id: low; width: 60; height: 60; Rectangle { anchors.fill: parent; color: "#808080" } }
    Item { id: high; width: 60; height: 60; Rectangle { anchors.fill: parent; color: "#ff8000" } }
    SBlendMode { id: blend; x: 410; y: 10; width: 60; height: 60; below: low; above: high }
    SMask { id: mask; x: 480; y: 10; width: 60; height: 60; mask: Component { SCircle { fill: "white" } } Rectangle { anchors.fill: parent; color: "#00ffff" } }
    SMeshGradient { id: mesh; x: 340; y: 80; width: 90; height: 90; meshWidth: 2; meshHeight: 2; colors: ["#ff0000", "#00ff00", "#0000ff", "#ffffff"] }
    SMeshGradient { id: badMesh; width: 50; height: 50; colors: ["red"] }
    SAsyncImage { id: photo; x: 440; y: 80; width: 90; height: 60 }
    SImage { id: pic; x: 540; y: 80; width: 90; height: 90; source: "../assets/landscape.png" }
    SCanvas { id: canvas; x: 10; y: 130; width: 60; height: 60; renderer: (c, size, date) => c.fill(c.path(p => p.addRect(0, 0, 30, 60)), "#ffff00") }
    SLayerEffect { id: layer; x: 80; y: 130; width: 60; height: 60; effect: "pixellate"; Rectangle { anchors.fill: parent; color: "#336699" } }
    Rectangle { id: card; x: 160; y: 150; width: 100; height: 60; color: "#ffffff"; transform: SRotation3DEffect { id: spin; target: card } }
    property int hits: 0
    Loader { id: pageLoader; active: false; anchors.fill: parent; source: "../pages/ShapesPage.qml" }
    function find(item, ok) { if (ok(item)) return item; for (const c of item.children) { const f = find(c, ok); if (f) return f; } return null; }
    function test_pageStopsWhatIsNotSeen() {
        pageLoader.active = true; wait(300);
        const page = pageLoader.item, canvas = find(page.contentItem, i => i.frames !== undefined && i.renderer), toggle = find(page.contentItem, i => i.toggleStyle === "switch" && i.text === "Анімація");
        toggle.isOn = true;
        page.contentY = canvas.mapToItem(page.contentItem, 0, 0).y - 100;
        const a = canvas.frames; tryVerify(() => canvas.frames > a + 5);
        page.contentY = 0; wait(80);
        const b = canvas.frames; wait(200); compare(canvas.frames, b);
        // A morph turned in flight goes on from the figure on the screen
        const morph = find(page.contentItem, i => i.matched !== undefined && i.progress !== undefined), demo = find(page.contentItem, i => i.kinds !== undefined && i.go !== undefined);
        demo.go(1); wait(90);
        verify(morph.progress > 0 && morph.progress < 1);
        const before = morph.commands[0];
        demo.go(2);
        fuzzyCompare(morph.commands[0][1], before[1], 0.5); fuzzyCompare(morph.commands[0][2], before[2], 0.5);
        tryVerify(() => Math.abs(morph.progress - 1) < 0.001, 3000);
        pageLoader.active = false;
    }

    function pixel(item, x, y) { const c = grabImage(item).pixel(x, y); return [c.r, c.g, c.b].map(v => Math.round(v * 255)); }
    function near3(a, b, by = 6) { for (let i = 0; i < 3; i++) verify(Math.abs(a[i] - b[i]) <= by, `${a} is not ${b}`); }
    function area(c) { return M.flatten(c).reduce((t, l) => t + M.area(l.p), 0); }

    function test_corners() {
        const c = M.roundedRect(100, 100, [30, 30, 30, 30], true);
        fuzzyCompare(c[0][1], 0, 1e-6); fuzzyCompare(c[0][2], 45.86, 0.01); // The curve starts 1.528 radius away
        fuzzyCompare(M.roundedRect(100, 100, [30, 30, 30, 30], false)[0][2], 30, 1e-6);
        fuzzyCompare(Math.abs(area(M.roundedRect(100, 60, [30, 30, 30, 30], false))), 40 * 60 + Math.PI * 900, 5);
        fuzzyCompare(M.roundedRect(100, 60, [90, 90, 90, 90], true)[0][2], 30, 0.01); // Too big a radius ends as a capsule
        for (const k of M.roundedRect(40, 20, [500, 0, 3, 0], true)) for (let i = 1; i < k.length; i++) verify(k[i] > -0.01 && k[i] < 40.01);
    }
    function test_booleans() {
        const a = M.roundedRect(60, 60, [0, 0, 0, 0], false), b = M.transform(a, [1, 0, 0, 1, 30, 30]), size = op => Math.abs(area(M.combine(a, b, op)));
        fuzzyCompare(size("intersection"), 900, 1); fuzzyCompare(size("union"), 6300, 1); fuzzyCompare(size("subtracting"), 2700, 1);
        const far = M.transform(a, [1, 0, 0, 1, 200, 0]), small = M.transform(a, [0.5, 0, 0, 0.5, 15, 15]);
        compare(M.combine(a, far, "intersection").length, 0);
        fuzzyCompare(Math.abs(area(M.combine(a, far, "union"))), 7200, 1);
        fuzzyCompare(Math.abs(area(M.combine(a, small, "subtracting"))), 2700, 1); // A hole
        fuzzyCompare(Math.abs(area(M.combine(a, a, "union"))), 3600, 2); // The same shape
        verify(M.combine(a, b, "lineIntersection").length > 0);
    }
    function test_trim() {
        const len = c => M.flatten(c).reduce((t, l) => t + l.p.reduce((s, p, i) => i ? s + Math.hypot(p[0] - l.p[i - 1][0], p[1] - l.p[i - 1][1]) : 0, 0), 0), r = M.roundedRect(100, 100, [0, 0, 0, 0], false);
        fuzzyCompare(len(M.trim(r, 0, 0.5)), 200, 0.01); fuzzyCompare(len(M.trim(r, 0.4, 0.65)), 100, 0.01);
        compare(M.trim(r, 0.7, 0.2).length, 0); compare(M.trim(r, 0, 1), r);
        trimmed.trimTo = 0.25; wait(30);
        near3(pixel(trimmed, 50, 1), [255, 255, 255], 14); near3(pixel(trimmed, 50, 98), [0, 0, 0]);
    }
    function test_morph() {
        const p = M.pair(M.ellipse(100, 100), M.star(100, 100, 5, 0.5), 240);
        compare(p[0].length, 240); compare(p[1].length, 240);
        fuzzyCompare(Math.abs(area(M.between(p, 0))), Math.PI * 2500, 30);
        for (const k of M.between(p, 1.2)) for (let i = 1; i < k.length; i++) verify(isFinite(k[i]));
    }
    function test_arcs() {
        const p = M.make(q => q.addArc(50, 50, 40, 0, 90, false)), box = M.flatten(p)[0].p;
        fuzzyCompare(box[box.length - 1][0], 50, 0.01); fuzzyCompare(box[box.length - 1][1], 90, 0.01);
        const t = M.flatten(M.make(q => q.move(0, 0).addArcTangent(100, 0, 100, 100, 20)))[0].p;
        fuzzyCompare(t[1][0], 80, 0.01); fuzzyCompare(t[t.length - 1][0], 100, 0.01); fuzzyCompare(t[t.length - 1][1], 20, 0.01);
    }
    function test_hitsFollowTheOutline() {
        hits = 0;
        mouseClick(round, 2, 2); compare(hits, 0);
        mouseClick(round, 50, 50); compare(hits, 1);
        compare(near.cornerRadius, 20);
    }
    function test_gradients() {
        near3(pixel(twoTone, 40, 20), [255, 0, 0]); near3(pixel(twoTone, 60, 20), [0, 0, 255]);
        near3(pixel(turn, 42, 42), [255, 0, 0]); near3(pixel(turn, 18, 42), [0, 255, 0]); // Clockwise from the right
    }
    function test_colorEffects() {
        near3(pixel(fx, 30, 30), [128, 64, 32]);
        fx.invert = 1; wait(30); near3(pixel(fx, 30, 30), [127, 191, 223]);
        fx.invert = 0; fx.grayscale = 1; wait(30); const g = pixel(fx, 30, 30); verify(Math.abs(g[0] - g[1]) < 3 && Math.abs(g[1] - g[2]) < 3);
        fx.grayscale = 0; fx.brightness = 0.5; wait(30); near3(pixel(fx, 30, 30), [255, 192, 160]);
        fx.brightness = 0; fx.hueRotation = 360; wait(30); near3(pixel(fx, 30, 30), [128, 64, 32]);
        fx.hueRotation = 0; fx.multiply = "#ff0000"; wait(30); near3(pixel(fx, 30, 30), [128, 0, 0]);
        fx.multiply = "white"; fx.luminanceToAlpha = true; wait(30); near3(pixel(fx, 30, 30), [0, 0, 0]);
        fx.luminanceToAlpha = false; verify(!fx.active);
    }
    function test_blendModes() {
        const want = { normal: [255, 128, 0], multiply: [128, 64, 0], screen: [255, 192, 128], darken: [128, 128, 0], lighten: [255, 128, 128], difference: [127, 0, 128], plusLighter: [255, 255, 128], destinationOver: [128, 128, 128], destinationOut: [0, 0, 0] };
        for (const m in want) { blend.mode = m; wait(30); near3(pixel(blend, 30, 30), want[m]); }
    }
    function test_maskMeshCanvasLayer() {
        near3(pixel(mask, 30, 30), [0, 255, 255]); near3(pixel(mask, 2, 2), [0, 0, 0]);
        near3(pixel(mesh, 2, 2), [255, 0, 0], 12); near3(pixel(mesh, 87, 2), [0, 255, 0], 12); near3(pixel(mesh, 2, 87), [0, 0, 255], 12);
        verify(!badMesh.valid);
        tryVerify(() => canvas.frames > 0); near3(pixel(canvas, 15, 30), [255, 255, 0]); near3(pixel(canvas, 45, 30), [0, 0, 0]);
        near3(pixel(layer, 30, 30), [51, 102, 153]);
        const before = canvas.frames; canvas.visible = false; canvas.date = new Date(); wait(60); compare(canvas.frames, before); canvas.visible = true;
    }
    function test_perspective() {
        const right = () => { const a = card.mapToItem(test, 100, 0), b = card.mapToItem(test, 100, 60); return b.y - a.y; }, left = () => { const a = card.mapToItem(test, 0, 0), b = card.mapToItem(test, 0, 60); return b.y - a.y; };
        spin.angle = 0; fuzzyCompare(right(), 60, 0.01);
        spin.angle = 45; verify(right() < 58); verify(left() > 62); // The right side goes away
        spin.perspective = 0; fuzzyCompare(right(), 60, 0.01);
        spin.angle = 0; spin.perspective = 1;
    }
    function test_asyncImage() {
        photo.waiting = true; photo.url = Qt.resolvedUrl("../assets/landscape.png"); compare(photo.phase, "empty");
        photo.waiting = false; tryCompare(photo, "phase", "success");
        photo.failed = true; compare(photo.phase, "failure"); wait(50);
        photo.retry(); compare(photo.attempts, 2); tryCompare(photo, "phase", "success");
        photo.url = Qt.resolvedUrl("../assets/none.png"); tryCompare(photo, "phase", "failure"); // Prints a warning of Qt
    }
    function test_imageSizes() {
        tryCompare(pic, "status", Image.Ready);
        pic.contentMode = "fit"; compare(pic.box, Qt.size(90, 60));
        pic.contentMode = "fill"; compare(pic.box, Qt.size(135, 90));
        pic.orientation = "right"; pic.contentMode = "fit"; compare(pic.box, Qt.size(90, 60)); compare(pic.natural, Qt.size(320, 480));
        pic.orientation = "up";
    }
}
