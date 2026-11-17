import QtQuick
import QtTest
import "../kit"
import "../kit/SLiquidTrack.js" as Liquid

TestCase {
    id: t
    name: "Selection"; when: windowShown; width: 700; height: 520; visible: true
    readonly property string out: "" // A folder with / at the end: keeps pictures of the held states
    Rectangle { anchors.fill: parent; color: Theme.groupedBg }
    SToggle { id: sw; x: 20; y: 20; text: "Wi-Fi"; toggleStyle: "switch"; onToggled: spy.toggles++ }
    SToggle { id: box; x: 160; y: 20; text: "Опція"; onToggled: spy.toggles++ }
    SToggle { id: push; x: 280; y: 20; text: "Фільтр"; toggleStyle: "button"; onToggled: spy.toggles++ }
    SPicker { id: seg; x: 20; y: 70; options: ["День", "Тиждень", { text: "Рік", enabled: false }, "Усе"]; selection: "День"; pickerStyle: "segmented"; onPicked: spy.picks++ }
    SPicker { id: multi; x: 420; y: 70; multiple: true; options: ["Ж", "К", "П"]; selections: ["Ж"]; pickerStyle: "segmented" }
    SPicker { id: radio; x: 20; y: 120; options: ["a", { text: "b", enabled: false }, "c"]; selection: "a"; pickerStyle: "radioGroup" }
    SPicker { id: inl; x: 140; y: 120; width: 200; options: ["a", "b", "c"]; selection: "a"; pickerStyle: "inline" }
    SPicker { id: pal; x: 380; y: 120; options: [{ icon: "star" }, { icon: "flag" }]; selection: "star"; pickerStyle: "palette" }
    SPicker { id: wheel; x: 480; y: 120; width: 120; options: Array.from({ length: 30 }, (_, i) => i); selection: 10; pickerStyle: "wheel" }
    SSlider { id: slider; x: 20; y: 300; width: 300; onEdited: spy.edits++ }
    SSlider { id: stepped; x: 340; y: 300; width: 200; from: 0; to: 10; step: 1; value: 3 }
    SSlider { id: tall; x: 580; y: 300; height: 160; vertical: true; value: 0.5 }
    SStepper { id: stepper; x: 20; y: 360; value: 5; from: 0; to: 12; hasField: true; text: "Копій" }
    SPicker { id: menu; x: 300; y: 360; options: ["PNG", "JPEG"]; selection: "PNG"; pickerStyle: "menu" }
    SLiquidTrackScene { id: scene; x: 0; y: 400; width: 700; height: 120; padding: 0
        SToggle { id: gsw; x: 20; y: 20; text: "Скло"; labelsHidden: true; toggleStyle: "switch"; design: "glass"; backdrop: scene.picture; onToggled: spy.toggles++ }
        SSlider { id: gsl; x: 130; y: 20; width: 220; design: "glass"; backdrop: scene.picture }
        SPicker { id: gpk; x: 370; y: 20; options: ["а", "б", "в"]; selection: "а"; pickerStyle: "segmented"; design: "glass"; backdrop: scene.picture }
        SStepper { id: gst; x: 540; y: 20; value: 1; showsValue: false; design: "glass"; backdrop: scene.picture }
        SSlider { id: gtall; x: 620; y: 5; height: 110; vertical: true; value: 0.5; design: "glass"; backdrop: scene.picture }
    }
    SSlider { id: wide; x: 560; y: 20; width: 130; value: 0.5; visible: true }
    readonly property var glassy: [gsw, gsl, gpk.view, gst, gtall]
    QtObject { id: spy; property int toggles; property int picks; property int edits }

    function init() {
        spy.toggles = spy.picks = spy.edits = 0;
        for (const c of [sw, box, push, seg, multi, radio, inl, pal, wheel, slider, stepped, tall, stepper]) c.enabled = true;
        sw.isOn = box.isOn = push.isOn = box.mixed = false;
        seg.selection = "День"; multi.selections = ["Ж"]; radio.selection = "a"; inl.selection = "a"; pal.selection = "star"; wheel.selection = 10;
        slider.value = 0; stepped.value = 3; tall.value = 0.5; stepper.value = 5; stepper.wraps = false;
        gsw.isOn = false; gsl.value = 0; gpk.selection = "а"; gst.value = 1; gtall.value = 0.5;
        Theme.slow = 1; stepped.visible = true; slider.controlSize = "regular"; slider.thickness = 0;
        Theme.reduceMotion = Theme.increaseContrast = false; Theme.springPace = Theme.springBounce = Theme.glassBend = Theme.glassRim = 1;
        wait(700);
    }
    function picture(name) { if (out) grabImage(t).save(out + name + ".png"); }
    function knobAt(on) { return Qt.point(sw.width - 50 + (on ? 34 : 14), sw.height / 2); }

    function test_switchClick() { mouseClick(sw, sw.width - 20, 10); verify(sw.isOn); compare(spy.toggles, 1); mouseClick(sw, 5, 8); verify(!sw.isOn); }
    function test_switchDragBack() {
        const p = knobAt(false);
        mousePress(sw, p.x, p.y); mouseMove(sw, p.x + 12, p.y); mouseMove(sw, p.x + 24, p.y); wait(250); picture("switch-held");
        mouseMove(sw, p.x + 1, p.y); mouseRelease(sw, p.x + 1, p.y);
        verify(!sw.isOn); compare(spy.toggles, 0);
    }
    function test_switchDragOver() {
        const p = knobAt(false);
        mousePress(sw, p.x, p.y); mouseMove(sw, p.x + 10, p.y); mouseMove(sw, p.x + 60, p.y + 40); verify(!sw.isOn);
        mouseRelease(sw, p.x + 60, p.y + 40); verify(sw.isOn); compare(spy.toggles, 1);
    }
    function test_toggleKeyboard() {
        for (const c of [sw, box]) { c.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Space); verify(c.isOn); verify(c.focusVisible); }
        push.forceActiveFocus(); compare(spy.toggles, 2);
    }
    function test_checkbox() {
        box.mixed = true; mouseClick(box, 5, 8); verify(box.isOn); verify(!box.mixed);
        mousePress(box, 5, 8); verify(box.down); mouseMove(box, 5, 90); verify(!box.down); mouseRelease(box, 5, 90); verify(box.isOn);
    }
    function test_toggleButton() { mouseClick(push); verify(push.isOn); mouseClick(push); verify(!push.isOn); compare(spy.toggles, 2); }
    function test_toggleDisabled() { for (const c of [sw, box, push]) { c.enabled = false; mouseClick(c, c.width - 10, 8); verify(!c.isOn); } compare(spy.toggles, 0); }

    function test_segmentHover() { mouseMove(seg, seg.width * 0.37, 12); wait(50); picture("segment-hover"); mousePress(seg, seg.width * 0.37, 12); wait(30); picture("segment-pressed"); mouseMove(seg, seg.width * 0.37, 90); mouseRelease(seg, seg.width * 0.37, 90); compare(seg.selection, "День"); }
    function test_rests() { // Nothing runs while it is at rest
        mouseClick(sw, sw.width - 20, 10); mouseClick(seg, seg.width * 0.37, 12); mouseClick(slider, 150, 11);
        const find = o => { let n = 0; for (const c of [...(o.children ?? []), ...(o.resources ?? []), ...(o.data ?? [])]) { if (c && c.lagSpeed !== undefined && c.running) n++; if (c && c.children) n += find(c); } return n; };
        verify(find(t) > 0); tryVerify(() => find(t) === 0, 3000);
    }
    function test_tabToRadio() {
        multi.view.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Tab);
        verify(radio.view.activeFocus); let ring = 0; for (const o of radio.view.children[0].children) if (o.focusVisible) ring++; compare(ring, 1); wait(350); picture("focus-radio"); keyClick(Qt.Key_Down); compare(radio.selection, "c");
        keyClick(Qt.Key_Tab); verify(inl.view.activeFocus); keyClick(Qt.Key_Tab); verify(pal.view.activeFocus); keyClick(Qt.Key_Tab); verify(wheel.view.activeFocus);
    }
    function test_focus() {
        const all = [[sw, sw], [box, box], [push.children[3], push], [seg.view, seg], [multi.view, multi], [radio.view, radio], [slider, slider], [stepper.buttons, stepper]];
        for (let i = 0; i < all.length; i++) { all[i][0].forceActiveFocus(Qt.TabFocusReason); wait(350); picture("focus-" + i); }
    }
    function test_segmentClick() {
        const w = seg.width / 4;
        mouseClick(seg, w * 1.5, 12); compare(seg.selection, "Тиждень"); compare(spy.picks, 1);
        mouseClick(seg, w * 2.5, 12); compare(seg.selection, "Тиждень");
        mousePress(seg, w * 3.5, 12); mouseMove(seg, w * 3.5, 90); mouseRelease(seg, w * 3.5, 90); compare(seg.selection, "Тиждень");
    }
    function test_segmentDrag() {
        const w = seg.width / 4;
        mousePress(seg, w / 2, 12); mouseMove(seg, w, 12); mouseMove(seg, w * 1.4, 12); wait(300); picture("segment-held");
        compare(seg.selection, "День"); mouseMove(seg, w * 4.5, 12); wait(200); mouseRelease(seg, w * 4.5, 12); compare(seg.selection, "Усе");
        tryVerify(() => Math.abs(seg.view.width - 4 - w * 4) < 8);
    }
    function test_segmentKeys() {
        seg.view.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Right); keyClick(Qt.Key_Right); compare(seg.selection, "Усе"); // Steps over the disabled one
        keyClick(Qt.Key_Right); compare(seg.selection, "Усе"); keyClick(Qt.Key_Left); compare(seg.selection, "Тиждень");
        multi.view.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Right); keyClick(Qt.Key_Space); compare(multi.selections, ["Ж", "К"]);
    }
    function test_segmentMulti() { mouseClick(multi, multi.width - 10, 12); compare(multi.selections, ["Ж", "П"]); mouseClick(multi, 10, 12); compare(multi.selections, ["П"]); }
    function test_radio() {
        mouseClick(radio, 6, radio.height - 6); compare(radio.selection, "c"); mouseClick(radio, 6, radio.height / 2); compare(radio.selection, "c");
        keyClick(Qt.Key_Up); compare(radio.selection, "a"); keyClick(Qt.Key_Up); compare(radio.selection, "a");
        radio.enabled = false; mouseClick(radio, 6, radio.height - 6); compare(radio.selection, "a");
    }
    function test_inlineAndPalette() {
        mouseClick(inl, 40, inl.height - 12); compare(inl.selection, "c"); keyClick(Qt.Key_Up); compare(inl.selection, "b");
        mouseClick(pal, pal.width - 8, 12); compare(pal.selection, "flag"); keyClick(Qt.Key_Left); compare(pal.selection, "star");
    }
    function test_wheel() {
        wheel.view.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Down); keyClick(Qt.Key_Down); compare(wheel.selection, 12);
        tryVerify(() => !wheel.view.moving); compare(wheel.view.middle(), 12);
        mouseClick(wheel, 60, wheel.height / 2 + 30); compare(wheel.selection, 13); tryVerify(() => !wheel.view.moving);
        mouseWheel(wheel, 60, 60, 0, 120); compare(wheel.selection, 12); tryVerify(() => !wheel.view.moving);
        wheel.selection = 29; tryVerify(() => !wheel.view.moving && wheel.view.middle() === 29); keyClick(Qt.Key_Down); compare(wheel.selection, 29);
    }
    function test_wheelFlick() {
        mousePress(wheel, 60, 110); for (let y = 100; y > 20; y -= 16) mouseMove(wheel, 60, y, 14);
        picture("wheel-flick"); mouseRelease(wheel, 60, 20); tryVerify(() => !wheel.view.moving, 4000);
        verify(wheel.selection > 13 && wheel.selection < 29, wheel.selection); console.log("flick to", wheel.selection); compare(wheel.view.middle(), wheel.selection);
    }
    function test_sliderDrag() {
        mousePress(slider, 11, 11); mouseMove(slider, 60, 11); mouseMove(slider, 161, 11); fuzzyCompare(slider.value, 150 / (300 - 22.4), 0.02);
        verify(slider.editing); wait(250); picture("slider-held");
        mouseMove(slider, 900, 11); compare(slider.value, 1); mouseRelease(slider, 900, 11); verify(!slider.editing); compare(slider.value, 1);
    }
    function test_sliderJump() { mouseClick(slider, 150, 11); fuzzyCompare(slider.value, 0.5, 0.01); }
    function test_sliderKeys() {
        slider.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Left); compare(slider.value, 0); compare(spy.edits, 0);
        keyClick(Qt.Key_Right); fuzzyCompare(slider.value, 0.05, 1e-6); keyClick(Qt.Key_End); compare(slider.value, 1); keyClick(Qt.Key_Home); compare(slider.value, 0);
        stepped.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Up); compare(stepped.value, 4); mouseWheel(stepped, 50, 10, 0, 120); compare(stepped.value, 5);
    }
    function test_sliderStep() { mouseClick(stepped, 100, 11); compare(stepped.value, 5); }
    function test_sliderVertical() { const x = tall.width / 2; mousePress(tall, x, 80); mouseMove(tall, x, 50); mouseMove(tall, x, 2); compare(tall.value, 1); wait(200); picture("slider-vertical"); mouseRelease(tall, x, 2); }
    function test_sliderDisabled() { slider.enabled = false; mouseClick(slider, 150, 11); compare(slider.value, 0); }

    function test_stepper() {
        const p = stepper.buttons;
        mouseClick(p, 8, 5); compare(stepper.value, 6); mouseClick(p, 8, p.height - 5); compare(stepper.value, 5);
        mousePress(p, 8, 5); mouseMove(p, 200, 5); mouseRelease(p, 200, 5); compare(stepper.value, 5);
        mouseClick(p, 8, 5, Qt.LeftButton, Qt.ShiftModifier); compare(stepper.value, 12);
        mouseClick(p, 8, 5); compare(stepper.value, 12); stepper.wraps = true; mouseClick(p, 8, 5); compare(stepper.value, 0);
    }
    function test_stepperHold() { mousePress(stepper.buttons, 8, 5); wait(1000); verify(stepper.value > 7, stepper.value); const v = stepper.value; mouseRelease(stepper.buttons, 8, 5); compare(stepper.value, v); }
    function test_stepperField() {
        const i = stepper.field.input;
        mouseClick(i); i.selectAll(); keyClick("9"); keyClick("9"); verify(stepper.invalid); keyClick(Qt.Key_Return); compare(stepper.value, 12); verify(!stepper.invalid); compare(i.text, "12");
        i.text = "abc"; i.commit(); compare(stepper.value, 12); compare(i.text, "12"); keyClick(Qt.Key_Down); compare(stepper.value, 11);
    }
    function test_reduceMotion() { Theme.reduceMotion = true; mouseClick(slider, 150, 11); wait(150); fuzzyCompare(slider.value, 0.5, 0.01); mouseClick(sw, sw.width - 20, 10); verify(sw.isOn); }
    function test_menu() { verify(menu.view.ready); const b = menu.view.children[0].item;
        b.take("JPEG"); compare(menu.selection, "JPEG"); menu.selection = "PNG"; compare(b.selection, "PNG"); compare(b.currentText, "PNG"); }

    function test_glassSwitch() { // The drop tears off the pool, may be turned back half way, and rests in the end
        const g = gsw.liquidTrack, off = g.leadPosition;
        mouseClick(gsw, gsw.width - 12, 14); verify(gsw.isOn); tryVerify(() => g.active);
        let torn = false; const look = () => { torn = torn || g.fluid.joined && g.fluid.waist > 0; }; g.nowChanged.connect(look); // Every step: it is short
        tryVerify(() => g.leadPosition > off + 9, 2000);
        const at = g.leadPosition; verify(g.fluid.lead.v > 0);
        mouseClick(gsw, gsw.width - 12, 14); verify(!gsw.isOn); fuzzyCompare(g.leadPosition, at, 6); verify(torn); g.nowChanged.disconnect(look); // Goes on from where it was
        tryVerify(() => !g.active, 4000); fuzzyCompare(g.leadPosition, off, 0.2); compare(spy.toggles, 2);
    }
    function test_glassSwitchDrag() {
        const g = gsw.liquidTrack, x = g.leadPosition;
        mousePress(gsw, x, 14); mouseMove(gsw, x + 10, 14); mouseMove(gsw, x + 20, 14); wait(300); fuzzyCompare(g.leadPosition, x + 20, 0.5);
        mouseMove(gsw, x + 1, 14); mouseRelease(gsw, x + 1, 14); verify(!gsw.isOn); compare(spy.toggles, 0);
    }
    function test_glassSlider() {
        const g = gsl.liquidTrack, x = g.leadPosition;
        mousePress(gsl, x, 13); mouseMove(gsl, x + 40, 13); mouseMove(gsl, x + 130, 13); wait(40);
        fuzzyCompare(g.leadPosition, x + 130, 6); verify(g.fluid.front.x < g.leadPosition - 5, "the fill comes later");
        mouseRelease(gsl, x + 130, 13); tryVerify(() => !g.active, 4000); fuzzyCompare(g.fluid.front.x, g.leadPosition, 0.3);
        mousePress(gtall, gtall.width / 2, 55); mouseMove(gtall, gtall.width / 2, 40); mouseMove(gtall, gtall.width / 2, 2); compare(gtall.value, 1); mouseRelease(gtall, gtall.width / 2, 2);
    }
    function test_glassPickerAndStepper() {
        mouseClick(gpk, gpk.width / 2, 15); compare(gpk.selection, "б"); verify(gpk.view.liquidTrack.active);
        mouseClick(gst.buttons, 8, 8); compare(gst.value, 2); mouseClick(gst.buttons, 8, gst.buttons.height - 8); compare(gst.value, 1);
        tryVerify(() => glassy.every(c => !c.liquidTrack.active), 4000);
    }
    // The color of what a press does: only while it is held, and what stands on it can be read
    function ratio(a, b) { const x = Theme.luminance(a), y = Theme.luminance(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); }
    function chroma(c) { return Math.max(c.r, c.g, c.b) - Math.min(c.r, c.g, c.b); }
    function spots(c, places) { const im = grabImage(t), p = c.mapToItem(t, 0, 0); return places.map(q => im.pixel(Math.round(p.x + q[0]), Math.round(p.y + q[1]))); }
    function test_pressColor_data() { return [{ tag: "dark", dark: true, liquid: true }, { tag: "light", dark: false, liquid: true }, { tag: "dark still", dark: true, liquid: false }, { tag: "light still", dark: false, liquid: false }]; }
    function test_pressColor(d) {
        const was = Theme.dark; Theme.dark = d.dark; Theme.liquid = d.liquid;
        seg.options = ["День", { text: "Тиждень", intent: "destructive" }, { text: "Рік", enabled: false }, { text: "Усе", intent: "change" }]; pal.options = [{ icon: "star" }, { icon: "flag", intent: "create" }]; wait(300);
        const cw = (seg.width - 4) / 4;
        for (const [c, x, y, places, least] of [[push, push.width / 2, push.height / 2, [[push.width / 2, 3], [push.width / 2, push.height - 3], [5, push.height / 2]], 4.5],
                [box, 8, box.height / 2, [[4, box.height / 2], [8, box.height / 2]], 3],
                [seg, cw * 1.5, seg.height / 2, [[cw * 1.5, 4], [cw * 1.5, seg.height - 4]], 4.5], [seg, cw * 3.5, seg.height / 2, [[cw * 3.5, 4], [cw * 3.5, seg.height - 4]], 4.5],
                [pal, pal.width - 10, pal.height / 2, [[pal.width - pal.height / 2, 3], [pal.width - 4, pal.height / 2]], 3]]) {
            mouseMove(t, 690, 390); wait(250); const rest = spots(c, places);
            mousePress(c, x, y); wait(280); const held = spots(c, places); mouseMove(c, x, y + 150); mouseRelease(c, x, y + 150);
            const what = `${c.text || c.label || c.pickerStyle} ${x}: ${held.map(p => ratio(p, Theme.label).toFixed(2))} ${chroma(rest[0]).toFixed(2)} > ${chroma(held[0]).toFixed(2)}`;
            verify(chroma(held[0]) > 0.1, what); verify(chroma(rest[0]) < 0.06, what); verify(held.every(p => ratio(p, Theme.label) >= least), what);
            mouseMove(t, 690, 390); tryVerify(() => { const now = spots(c, places); return now.every((p, i) => Math.abs(chroma(p) - chroma(rest[i])) < 0.03); }, 3000, "gone: " + what);
        }
        push.isOn = true; wait(300); compare(push.pressColor.a, 0); push.isOn = false; compare(slider.pressColor.a, 0); compare(stepper.pressColor?.a ?? 0, 0);
        seg.options = ["День", "Тиждень", { text: "Рік", enabled: false }, "Усе"]; pal.options = [{ icon: "star" }, { icon: "flag" }]; Theme.liquid = true; Theme.dark = was;
    }
    function test_pressColorSwitch() { // Off: its color wells up under the knob, and goes again when nothing has come of it
        const p = knobAt(false); let g; verify(!sw.liquidTrack, "nothing flows at rest");
        mousePress(sw, p.x, p.y); g = sw.liquidTrack; compare(g.now.pool.z, 0); wait(300); verify(g.now.pool.z > 2); verify(g.now.pool.y < sw.thumb.width * 1.4, "only under the knob"); picture("switch-hint");
        mouseMove(sw, p.x + 10, p.y); mouseMove(sw, p.x + 1, p.y); mouseRelease(sw, p.x + 1, p.y); verify(!sw.isOn); tryVerify(() => !sw.liquidTrack, 4000);
        sw.isOn = true; g = sw.liquidTrack; verify(g, "flows when something else turns it on"); sw.intent = "destructive"; tryVerify(() => !sw.liquidTrack, 4000);
        mousePress(sw, knobAt(true).x, p.y); g = sw.liquidTrack; compare(Qt.color(g.paints[0]), sw.tint); tryVerify(() => Qt.colorEqual(g.paints[0], Theme.red), 1000); mouseMove(sw, p.x, p.y); mouseRelease(sw, p.x, p.y); verify(!sw.isOn); sw.intent = ""; tryVerify(() => Qt.colorEqual(sw.liquidTrack?.paints[0] ?? sw.tint, sw.tint), 1000);
    }
    // Color lies only in the fill, the pool and the drop: whole shapes, no specks around them, and the drop is round
    function islands(c, box) { // Connected colored areas of a picture: { n, w, h }
        const im = grabImage(t), p = c.mapToItem(t, 0, 0), W = box.width, H = box.height, on = [], out = [];
        for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const q = im.pixel(Math.round(p.x) + box.x + x, Math.round(p.y) + box.y + y); on.push(q.b - q.r > 0.1); }
        for (let i = 0; i < on.length; i++) { if (!on[i]) continue; on[i] = false; const todo = [i]; let n = 0, x0 = W, x1 = 0, y0 = H, y1 = 0;
            while (todo.length) { const k = todo.pop(), x = k % W, y = (k - x) / W; n++; x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y);
                for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) { const u = x + dx, v = y + dy; if (u >= 0 && v >= 0 && u < W && v < H && on[v * W + u]) { on[v * W + u] = false; todo.push(v * W + u); } } }
            out.push({ n: n, x: x0, y: y0, w: x1 - x0 + 1, h: y1 - y0 + 1 }); }
        return out;
    }
    function test_dropIsWhole_data() { return [{ tag: "dark thin", dark: true, thick: 0 }, { tag: "light thin", dark: false, thick: 0 }, { tag: "dark tall", dark: true, thick: 28 }, { tag: "light tall", dark: false, thick: 28 }]; }
    function test_dropIsWhole(d) {
        const was = Theme.dark; Theme.dark = d.dark; Theme.slow = 2; stepped.visible = false; slider.controlSize = "extraLarge"; slider.thickness = d.thick; slider.value = 0.15; wait(1200);
        const y = slider.height / 2, box = Qt.rect(-14, -14, slider.width + 28, slider.height + 28), x = slider.thumb.place + slider.thumb.span / 2; let alone = 0;
        mousePress(slider, x, y); const f = slider.liquidTrack.fluid;
        for (let i = 0; i < 30; i++) {
            mouseMove(slider, x + (i < 12 ? i * 5 : 150 + (i - 12) * 3), y, 12); // Slowly until the lens is whole, then away from the pool at once
            const all = islands(slider, box), what = `${i}: ${JSON.stringify(all)}`;
            const l = slider.thumb.lensItem, c = slider.mapToItem(t, 0, 0), hx = l.width / 2 - l.pad, hy = l.height / 2 - l.pad; // On the very outline the fill comes in as single pixels
            const rim = o => { const dx = Math.max(0, Math.abs(c.x + box.x + o.x + o.w / 2 - l.x - l.width / 2) - hx + hy), dy = c.y + box.y + o.y + o.h / 2 - l.y - l.height / 2; return Math.abs(Math.hypot(dx, dy) - hy) < 3; };
            if (slider.thumb.glass > 0.6) verify(all.filter(o => o.n >= 12).length <= 3 && all.every(o => o.n >= 12 || rim(o)), what);
            if (!f.joined && f.horn1.x < 1.5 && slider.thumb.glass > 0.8) { const o = all.sort((a, b) => b.x - a.x)[0]; if (o.x > 14 && o.n >= 12) { alone++; const full = o.n / (o.w * o.h); verify(full > 0.66 && full < 0.9, "round " + full.toFixed(2) + " " + what); } }
        }
        mouseRelease(slider, x + 201, y); verify(alone > 0 || d.thick > 0, `it came off ${f.joined} ${f.waist} ${slider.thumb.glass}`); Theme.slow = 1; stepped.visible = true; slider.controlSize = "regular"; slider.thickness = 0; Theme.dark = was; tryVerify(() => !slider.thumb.lifted, 4000);
    }
    function test_lensAtWindowEdge() { // Past the edge of the window there is no picture. It showed as a gray spot
        const back = t.children.find(c => c.color !== undefined && c.width === t.width), was = slider.x; back.color = slider.tint = "#c02020"; slider.x = 0; slider.controlSize = "extraLarge"; wait(300);
        mousePress(slider, 14, slider.height / 2); wait(400); const l = slider.thumb.lensItem, im = grabImage(t); verify(slider.thumb.lifted);
        for (const dy of [-9, -7, 7, 9]) for (let i = 5; i < 14; i++) { const x = Math.round(l.x + l.pad) + i, c = im.pixel(x, Math.round(l.y + l.height / 2) + dy); if (x >= 0) verify(c.r - c.g > 0.2, `${x} ${dy} ${c}`); }
        mouseRelease(slider, 14, 11); slider.x = was; slider.tint = Qt.binding(() => Theme.accent); back.color = Qt.binding(() => Theme.groupedBg);
    }
    function test_segmentRest() { // What a click leaves behind lies towards the target and never further from the drop than Liquid.leash
        const v = gpk.view, g = v.liquidTrack, o = ["а", "б", "в"], most = Liquid.leash({ leadY: g.leadY }) + 0.5, at = i => v.inset + v.cell * (i + 0.5);
        for (const pace of [1, 3]) for (const [from, to, then] of [[0, 1], [1, 2], [2, 0], [0, 2], [2, 1], [1, 0], [0, 2, 0], [0, 1, 2], [2, 1, 2]]) {
            gpk.selection = o[from]; tryVerify(() => !g.active, 9000); Theme.springPace = pace;
            const plate = Qt.point(at(from) - g.leadX, at(from) + g.leadX), dir = Math.sign(to - from); let seen = 0;
            mouseClick(gpk, at(to), 15); compare(gpk.selection, o[to]);
            for (let i = 0; i < 26; i++) {
                if (i === 9 && then !== undefined) mouseClick(gpk, at(then), 15);
                const n = g.now, a = n.pool.x, b = n.pool.y, what = `${from}>${to}>${then} ${i}: rest ${a} ${b} drop ${n.drop.x} ${n.drop.y}`;
                if (n.pool.z > 0) {
                    seen++; verify(Math.max(a - n.drop.x, n.drop.x - b) - n.drop.y <= most, what);
                    if (then === undefined || i < 9) verify(dir * ((a + b) / 2 - at(from)) > -0.5, what);
                    if (i === 0) { fuzzyCompare(Math.min(a, n.drop.x - n.drop.y), plate.x, 6, what); fuzzyCompare(Math.max(b, n.drop.x + n.drop.y), plate.y, 6, what); } // No jump
                }
                wait(16);
            }
            verify(seen > 3, "it is there"); tryVerify(() => !g.active, 9000); compare(g.now.pool.z, 0); fuzzyCompare(g.now.lead, at(then ?? to), 0.2); Theme.springPace = 1;
        }
    }
    function test_glassFallback() { // Plain and of the same size when the effect is not allowed
        const w = glassy.map(c => c.width + "x" + c.height).join(); Theme.increaseContrast = true;
        verify(glassy.every(c => !c.liquidTrack)); compare(glassy.map(c => c.width + "x" + c.height).join(), w);
        mouseClick(gsw, gsw.width - 12, 14); verify(gsw.isOn); mouseClick(gpk, gpk.width / 2, 15); compare(gpk.selection, "б");
        Theme.increaseContrast = false; verify(glassy.every(c => c.liquidTrack)); picture("glass-back");
    }

    function test_oneLens() { // A switch, a thin, a tall and an upright slider, plain and glass: one part
        const all = [sw, slider, tall, gsw, gsl, gtall].map(c => c.thumb); wide.thickness = 40; all.push(wide.thumb); wide.controlSize = "large";
        for (const a of all) for (const key of ["aspect", "body", "growX", "growY", "overhang"]) fuzzyCompare(a.optics[key], sw.thumb.optics[key], key === "aspect" ? 0.06 : 1e-6, key); // Whole pixels
        verify(all.every(a => a.lensItem.fragmentShader === sw.thumb.lensItem.fragmentShader));
        mousePress(slider, 13, 11); mouseMove(slider, 60, 11); mouseMove(slider, 120, 11); wait(150); verify(slider.thumb.lifted); fuzzyCompare(slider.thumb.place + slider.thumb.span / 2, 120, 1.5, "under the pointer");
        mouseRelease(slider, 120, 11); tryVerify(() => !slider.thumb.lifted, 3000);
    }
    function cleanupTestCase() { Theme.springPace = Theme.springBounce = Theme.glassBend = Theme.glassRim = 1; }
    function test_taste() { // Springs and lens follow the settings, at 1 they are what they were
        const as = (pace, bounce) => { Theme.springPace = pace; Theme.springBounce = bounce; Liquid.feel(pace, bounce, Theme.springDamping); return Liquid.tuned(400, 20); };
        const usual = as(1, 1); compare(usual.k, 400); compare(usual.c, 20); // Fraction 0.5
        const slow = as(2, 1); fuzzyCompare(slow.k, 100, 1e-6); fuzzyCompare(slow.c, 10, 1e-6);
        const dead = as(1, 0); fuzzyCompare(dead.k, 400, 1e-6); fuzzyCompare(dead.c, 40, 1e-6);
        as(2, 1); fuzzyCompare(Liquid.tuned(400, 44).c, 22, 1e-6, "1.1 stays"); as(0.01, 1); verify(Liquid.tuned(400, 20).k < 4000, "not less than 0.1 s");
        const way = pace => { as(pace, 1); const from = sw.thumb.targetX; mouseClick(sw, sw.width - 20, 10); let sum = 0; for (let i = 0; i < 12; i++) { wait(16); sum += Math.abs(sw.thumb.targetX - from); } tryVerify(() => !sw.liquidTrack && !sw.thumb.lifted, 9000); return sum; };
        const at1 = way(1), at3 = way(3); verify(at3 < at1 * 0.75, `${at1} ${at3}`);
        Theme.springPace = 3; mousePress(slider, 13, 11); mouseMove(slider, 60, 11); mouseMove(slider, 120, 11); wait(150); fuzzyCompare(slider.thumb.place + slider.thumb.span / 2, 120, 1.5, "still under the pointer");
        const shot = () => { const im = grabImage(t), l = []; for (let x = 95; x < 146; x++) for (let y = 295; y < 326; y++) l.push(im.pixel(x, y)); return l; }, differs = (a, b) => a.some((c, i) => Math.abs(c.r - b[i].r) + Math.abs(c.g - b[i].g) + Math.abs(c.b - b[i].b) > 0.1);
        wait(2500); const one = shot(); Theme.glassBend = 0; wait(60); const flat = shot(); verify(differs(one, flat), "bend"); Theme.glassBend = 1; Theme.glassRim = 0; wait(60); verify(differs(one, shot()), "rim");
        Theme.glassRim = 1; wait(60); verify(!differs(one, shot()), "back to the look of the kit"); mouseRelease(slider, 120, 11); Theme.springPace = 1; tryVerify(() => !slider.thumb.lifted, 5000);
    }
    function test_newSizeIsNotAMove() { // The thumb does not fly to its place when the layout changes, nor does the liquid wake up
        for (const c of [slider, gsl]) {
            const w = c.width, at = c.fraction, mid = () => c.thumb.place + c.thumb.span / 2;
            tryVerify(() => !c.liquidTrack?.active, 4000);
            c.width = w - 60;
            const now = mid(); wait(60); fuzzyCompare(mid(), now, 0.1); verify(!c.liquidTrack?.active || c.liquidTrack.fluid.energy === 0); wait(400); fuzzyCompare(mid(), now, 0.1); compare(c.fraction, at);
            c.width = w; wait(60);
        }
    }
    // A pulled part stays inside of the outline with its gap, and the far end does not move
    function inTrack(g, part) { // From the numbers the shader gets
        const n = g.now, d = n[part], y = part === "drop" ? n.aside.x : part === "a" ? n.aside.y : n.aside.z, gap = n.aside.w, k = part === "drop" ? n.give.x : part === "a" ? n.give.y : n.give.z;
        const out = Math.max(d.x + d.y + gap - g.length, gap - d.x + d.y, Math.abs(y) + d.z + gap - g.half);
        return gap > 0 && (out < 0.05 || k > 0);
    }
    function columns(item, x0, y0, w, h) { const im = grabImage(t), p = item.mapToItem(t, 0, 0), l = []; for (let x = 0; x < w; x += 2) for (let y = 0; y < h; y += 2) l.push(im.pixel(Math.round(p.x) + x0 + x, Math.round(p.y) + y0 + y)); return l; }
    // The light of the finger only makes it brighter. An edge that has moved would leave darker places too
    function same(now, before) { let up = 0, down = 0; now.forEach((c, i) => { const d = c.r + c.g + c.b - before[i].r - before[i].g - before[i].b; up = Math.max(up, d / 3); down = Math.max(down, -d / 3); }); if (down > 0.06 || up > 0.2) console.log("differs by", up, down); return down <= 0.06 && up <= 0.2; }
    function test_pulledGlass() {
        const g = gpk.view.liquidTrack, w = gpk.width, h = gpk.height, right = () => columns(gpk, Math.round(w * 0.62), -8, Math.round(w * 0.38) + 8, h + 16), still = right();
        for (const [dx, dy] of [[-60, 0], [0, -40], [0, 40], [-40, 30]]) {
            mousePress(gpk, 14, h / 2); mouseMove(gpk, 9, h / 2); let far = 0;
            for (let i = 1; i <= 8; i++) { mouseMove(gpk, 14 + dx * i / 8, h / 2 + dy * i / 8, 12); verify(inTrack(g, "drop")); far = Math.max(far, g.now.give.x); compare(same(right(), still), true, "far end"); }
            wait(150); picture(`pull-${dx},${dy}`); verify(g.now.give.x > 0, "stretches"); mouseRelease(gpk, 14 + dx, h / 2 + dy);
            for (let i = 0; i < 10; i++) { verify(inTrack(g, "drop")); compare(same(right(), still), true, "far end after"); wait(20); }
            tryVerify(() => !g.active, 3000); verify(g.now.give.x < 0.2);
        }
    }
    function test_pulledStepper() {
        for (const s of [gst, stepper]) {
            const b = s.buttons, g = s.liquidTrack, h = b.height, w = b.width, low = () => columns(b, -6, h - 6, w + 12, 12), still = low();
            for (const [dx, dy] of [[-14, 0], [14, 0], [0, -14]]) {
                mousePress(b, w / 2, 8); for (let i = 1; i <= 6; i++) { mouseMove(b, w / 2 + dx * i / 6, 8 + dy * i / 6, 12); verify(inTrack(g, "a")); verify(inTrack(g, "b")); fuzzyCompare(g.now.b.x - g.now.b.y, g.inset, 0.05); compare(same(low(), still), true, "the lower end stays"); }
                wait(150); verify(g.now.give.y > 0); mouseMove(b, w / 2, 300); mouseRelease(b, w / 2, 300);
                for (let i = 0; i < 10; i++) { verify(inTrack(g, "a")); fuzzyCompare(g.now.b.x - g.now.b.y, g.inset, 0.05); wait(20); }
                tryVerify(() => !g.active, 3000);
            }
        }
    }
    function test_pulledSegment() {
        const v = seg.view, h = seg.height; let hull = null, sel = null; for (const c of v.children) { if (c.outlineAt) hull = c; if (c.pace !== undefined) sel = c; }
        const right = () => columns(seg, Math.round(seg.width * 0.6), -6, Math.round(seg.width * 0.4) + 6, h + 12), still = right();
        const inside = () => { const k = sel.radius * 0.2929; return [[0, sel.height / 2], [sel.width, sel.height / 2], [sel.width / 2, 0], [sel.width / 2, sel.height], [k, k], [k, sel.height - k]].every(p => hull.outlineAt(sel.x + p[0], sel.y + p[1]) < -v.inset + 0.6); };
        for (const [dx, dy] of [[-70, 0], [0, -30], [0, 30]]) {
            mousePress(seg, 20, h / 2); mouseMove(seg, 14, h / 2);
            for (let i = 1; i <= 8; i++) { mouseMove(seg, 20 + dx * i / 8, h / 2 + dy * i / 8, 14); verify(inside()); compare(same(right(), still), true, "far end"); }
            wait(150); verify(hull.pulled); mouseRelease(seg, 20 + dx, h / 2 + dy); for (let i = 0; i < 12; i++) { verify(inside()); wait(20); } tryVerify(() => !hull.pulled, 3000);
        }
    }
}
