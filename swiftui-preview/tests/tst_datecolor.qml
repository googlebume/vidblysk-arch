import QtQuick
import QtTest
import "../kit"
import "../kit/SDateMath.js" as M

Item {
    id: stage
    width: 900; height: 700
    readonly property date start: new Date(2026, 11, 23, 10, 9)
    Item {
        id: scene
        anchors.fill: parent
        Rectangle { anchors.fill: parent; color: Theme.windowBg }
        SDatePicker { id: field; x: 20; y: 20; displayedComponents: "both" }
        SDatePicker { id: compact; x: 320; y: 20; datePickerStyle: "compact"; displayedComponents: "both" }
        SDatePicker { id: graphical; x: 20; y: 70; datePickerStyle: "graphical"; displayedComponents: "both" }
        SDatePicker { id: wheel; x: 480; y: 70; datePickerStyle: "wheel" }
        SMultiDatePicker { id: multi; x: 480; y: 230 }
        SColorPicker { id: colorA; x: 20; y: 400; selection: "#ff0000" }
        SColorPicker { id: colorB; x: 120; y: 400; selection: "#0000ff"; supportsOpacity: false }
        SImageWell { id: imageWell; x: 20; y: 450 }
        Item { id: carrier; property url imageSource; x: 200; y: 600; width: 10; height: 10; Drag.active: dragOn; property bool dragOn: false; Drag.hotSpot: Qt.point(5, 5) }
        SDigitEntry { id: digits; x: 200; y: 450 }
    }
    SignalSpy { id: completed; target: digits; signalName: "completed" }

    TestCase {
        name: "DateColor"; when: windowShown
        function shoot(name) {
            const dir = "/tmp/swiftui-preview/date/";
            let done = false;
            stage.Window.window.contentItem.grabToImage(r => { r.saveToFile(dir + name + ".png"); done = true; });
            tryVerify(() => done);
        }
        function show(d) { return Qt.formatDateTime(d, "yyyy-MM-dd HH:mm"); }
        function cellPoint(grid, day) { // The day of the shown month
            const y = Math.floor(grid.month / 12), m = grid.month % 12;
            const i = M.mod(new Date(y, m, 1).getDay() - 1, 7) + day - 1;
            const p = grid.mapToItem(stage, 0, grid.implicitHeight - grid.cell * 6);
            return Qt.point(p.x + (i % 7 + 0.5) * grid.cell, p.y + (Math.floor(i / 7) + 0.5) * grid.cell);
        }
        function init() {
            Theme.backdrop = scene; Theme.reduceMotion = false;
            for (const p of [field, compact, graphical, wheel]) { p.minimumDate = undefined; p.maximumDate = undefined; p.selection = stage.start; p.enabled = true; p.hourCycle = 24; p.locale = Qt.locale("uk_UA"); }
            multi.selection = []; multi.enabled = true; colorA.selection = "#ff0000"; colorB.selection = "#0000ff";
            imageWell.source = ""; imageWell.problem = ""; imageWell.enabled = true; digits.clear(); digits.invalid = false; digits.working = false; completed.clear();
            tryVerify(() => !graphical.view.days.sliding);
        }
        function keys(text) { for (const c of text) keyClick(c); }

        // Text fields of a date
        function test_fieldTyping() {
            const f = field.view;
            f.forceActiveFocus(Qt.TabFocusReason);
            compare(f.currentKind, "day");
            keys("5"); compare(show(field.selection), "2026-12-05 10:09");
            keyClick(Qt.Key_Right); keys("2"); compare(show(field.selection), "2026-02-05 10:09");
            keyClick(Qt.Key_Tab); keys("2028"); compare(show(field.selection), "2028-02-05 10:09");
            keyClick(Qt.Key_Tab); keys("1"); compare(f.typed, "1"); compare(field.selection.getHours(), 10);
            keyClick(Qt.Key_Right); compare(field.selection.getHours(), 1); // Leaving takes what is typed
            keys("4"); keyClick(Qt.Key_Escape); compare(f.typed, ""); compare(field.selection.getMinutes(), 9);
        }
        function test_fieldSteps() {
            const f = field.view;
            f.forceActiveFocus(Qt.TabFocusReason);
            field.selection = new Date(2026, 11, 31, 23, 59);
            keyClick(Qt.Key_Up); compare(show(field.selection), "2026-12-01 23:59");
            keyClick(Qt.Key_Down); keyClick(Qt.Key_Right); keyClick(Qt.Key_Up); compare(show(field.selection), "2026-01-31 23:59");
            keyClick(Qt.Key_Up); compare(show(field.selection), "2026-02-28 23:59");
        }
        function test_fieldTabLeaves() {
            const f = field.view;
            f.forceActiveFocus(Qt.TabFocusReason); f.current = 0;
            for (let i = 0; i < 4; i++) { keyClick(Qt.Key_Tab); verify(f.activeFocus); }
            keyClick(Qt.Key_Tab); verify(!f.activeFocus);
        }
        function test_fieldLimits() {
            field.minimumDate = new Date(2026, 11, 20); field.maximumDate = new Date(2026, 11, 25, 23, 59);
            field.view.forceActiveFocus(Qt.TabFocusReason);
            keys("31"); compare(field.selection.getDate(), 25);
            keyClick(Qt.Key_Up); compare(field.selection.getDate(), 25);
            keys("02"); compare(field.selection.getDate(), 20);
        }
        function test_field12() {
            field.locale = Qt.locale("en_US"); field.hourCycle = 12;
            const f = field.view;
            compare(f.parts[0].kind, "month");
            f.forceActiveFocus(Qt.TabFocusReason);
            for (let i = 0; i < 5; i++) keyClick(Qt.Key_Right);
            compare(f.currentKind, "period");
            keys("p"); compare(field.selection.getHours(), 22);
            keyClick(Qt.Key_Left); keyClick(Qt.Key_Left); keys("12"); compare(field.selection.getHours(), 12);
        }
        function test_fieldDisabled() { field.enabled = false; mouseClick(field.view, 20, 14); verify(!field.view.activeFocus); }
        function test_stepperButtons() {
            const f = field.view;
            mouseClick(f, 20, 14); compare(f.currentKind, "day");
            mouseClick(f, f.width - 5, 5); compare(field.selection.getDate(), 24);
            mouseClick(f, f.width - 5, f.height - 5); mouseClick(f, f.width - 5, f.height - 5); compare(field.selection.getDate(), 22);
            mousePress(f, f.width - 5, 5); mouseMove(f, f.width + 90, 90); mouseRelease(f, f.width + 90, 90); compare(field.selection.getDate(), 22);
        }

        // Calendar
        function test_calendarClickAndDrag() {
            const g = graphical.view.days;
            let p = cellPoint(g, 10);
            mousePress(stage, p.x, p.y); compare(graphical.selection.getDate(), 10); // At once
            p = cellPoint(g, 11); mouseMove(stage, p.x, p.y); compare(graphical.selection.getDate(), 11);
            mouseRelease(stage, p.x, p.y); compare(show(graphical.selection), "2026-12-11 10:09");
            mousePress(stage, p.x, p.y + g.cell); compare(graphical.selection.getDate(), 18);
            mouseMove(stage, p.x, 690); mouseRelease(stage, p.x, 690); compare(graphical.selection.getDate(), 11); // Released outside: back
        }
        function test_calendarKeyboard() {
            const g = graphical.view.days;
            g.forceActiveFocus(Qt.TabFocusReason);
            if (!g.byKeyboard) { keyClick(Qt.Key_Right); keyClick(Qt.Key_Left); }
            keyClick(Qt.Key_Down); compare(show(graphical.selection), "2026-12-30 10:09");
            keyClick(Qt.Key_Down); compare(show(graphical.selection), "2027-01-06 10:09"); compare(g.month, 2027 * 12);
            keyClick(Qt.Key_PageUp); compare(graphical.selection.getMonth(), 11);
            keyClick(Qt.Key_PageDown, Qt.ShiftModifier); compare(graphical.selection.getFullYear(), 2027);
            keyClick(Qt.Key_Home); compare(graphical.selection.getDate(), 1);
            keyClick(Qt.Key_End); compare(graphical.selection.getDate(), 31);
            wait(400); shoot("t-calendar-keys");
        }
        function test_calendarSlideRedirects() {
            const g = graphical.view.days;
            g.show(g.month + 1); wait(60); verify(g.sliding);
            g.show(g.month - 1); compare(g.month, 2026 * 12 + 11);
            tryVerify(() => !g.sliding);
        }
        function test_calendarLimits() {
            graphical.minimumDate = new Date(2026, 11, 10); graphical.maximumDate = new Date(2026, 11, 28, 23, 59);
            const g = graphical.view.days, p = cellPoint(g, 5);
            mouseClick(stage, p.x, p.y); compare(graphical.selection.getDate(), 23);
            g.show(g.month - 3); compare(g.month, 2026 * 12 + 11);
            g.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_PageUp); compare(graphical.selection.getDate(), 10);
        }
        function test_monthChooser() {
            const g = graphical.view.days;
            g.choosingMonth = true; wait(300); shoot("t-month-chooser"); g.choosingMonth = false; wait(250);
        }
        function test_multi() {
            const g = multi.grid;
            let p = cellPoint(g, 8); mousePress(stage, p.x, p.y);
            for (const d of [9, 10]) { p = cellPoint(g, d); mouseMove(stage, p.x, p.y); }
            mouseRelease(stage, p.x, p.y);
            compare(multi.selection.map(d => d.getDate()), [8, 9, 10]);
            mouseClick(stage, p.x, p.y); compare(multi.selection.length, 2);
            keyClick(Qt.Key_Right); compare(multi.selection.length, 2); keyClick(Qt.Key_Space); compare(multi.selection.map(d => d.getDate()), [8, 9, 11]);
        }

        // Clock
        function at(clock, degrees, far) { const a = degrees * Math.PI / 180, r = clock.width / 2; return Qt.point(r + Math.sin(a) * r * far, r - Math.cos(a) * r * far); }
        function test_clockMinutesPassTheHour() {
            graphical.selection = new Date(2026, 11, 23, 10, 50); wait(700);
            const c = graphical.view.time.face;
            let p = at(c, 300, 0.7); mousePress(c, p.x, p.y); compare(c.held, "minute");
            for (let a = 310; a <= 390; a += 10) { p = at(c, a, 0.7); mouseMove(c, p.x, p.y); }
            mouseRelease(c, p.x, p.y);
            compare(show(graphical.selection), "2026-12-23 11:05");
        }
        function test_clockHours() {
            graphical.selection = new Date(2026, 11, 23, 11, 0); wait(700);
            const c = graphical.view.time.face;
            let p = at(c, 330, 0.35); mousePress(c, p.x, p.y); compare(c.held, "hour");
            for (let a = 340; a <= 390; a += 10) { p = at(c, a, 0.35); mouseMove(c, p.x, p.y); }
            mouseRelease(c, p.x, p.y);
            compare(show(graphical.selection), "2026-12-23 13:00"); // Past 12 it is the afternoon
        }
        function test_clockKeyboard() {
            const c = graphical.view.time.face;
            c.forceActiveFocus(Qt.TabFocusReason);
            keyClick(Qt.Key_Up); keyClick(Qt.Key_PageUp); compare(show(graphical.selection), "2026-12-23 11:10");
        }
        function test_wheel() {
            const w = wheel.view, col = w.children[1].children[0];
            mousePress(col, 20, 70); mouseMove(col, 20, 55); mouseMove(col, 20, 42); wait(120); mouseRelease(col, 20, 42);
            compare(wheel.selection.getDate(), 24);
            keyClick(Qt.Key_Down); compare(wheel.selection.getDate(), 25);
            wheel.maximumDate = new Date(2026, 11, 26); keyClick(Qt.Key_PageDown); compare(wheel.selection.getDate(), 26);
        }

        // Compact with a popup
        function test_compact() {
            const f = compact.view;
            mouseClick(f, 20, 14); tryVerify(() => compact.popup.opened); verify(!compact.popup.time);
            wait(500); shoot("t-compact-date");
            keys("7"); compare(compact.selection.getDate(), 7); // The field still takes digits
            mouseClick(f, 20, 14); tryVerify(() => !compact.popup.visible);
            mouseClick(f, f.width - 20, 14); tryVerify(() => compact.popup.opened); verify(compact.popup.time);
            wait(500); shoot("t-compact-time");
            keyClick(Qt.Key_Escape); tryVerify(() => !compact.popup.visible);
        }
        function test_compactKeyboard() {
            compact.view.forceActiveFocus(Qt.TabFocusReason); compact.view.current = 0;
            keyClick(Qt.Key_Space); tryVerify(() => compact.popup.opened);
            keyClick(Qt.Key_Right); compare(compact.selection.getDate(), 24);
            keyClick(Qt.Key_Escape); tryVerify(() => !compact.popup.visible); verify(compact.view.activeFocus);
            keyClick(Qt.Key_Space); tryVerify(() => compact.popup.opened); keyClick(Qt.Key_Return); tryVerify(() => !compact.popup.visible);
        }

        function test_reducedMotion() {
            Theme.reduceMotion = true; Theme.dark = false;
            const g = graphical.view.days; g.show(g.month + 1); verify(!g.sliding);
            mouseClick(compact.view, 20, 14); tryVerify(() => compact.popup.opened); compare(compact.popup.grow, 1);
            wait(300); shoot("t-compact-light");
            compact.popup.close(); tryVerify(() => !compact.popup.visible); g.show(g.month - 1);
            Theme.reduceMotion = false; Theme.dark = true;
        }

        // Color
        function openColor(picker) { mouseClick(picker.well); tryVerify(() => picker.popup.opened); return picker.panel; }
        function closeColor(picker) { picker.popup.close(); tryVerify(() => !picker.popup.visible); }
        function test_colorPanel_data() { return [{ tag: "grid", mode: 0 }, { tag: "wheel", mode: 1 }, { tag: "sliders", mode: 2 }]; }
        function test_colorPanel(row) {
            const p = openColor(colorA);
            p.mode = row.mode; wait(500);
            shoot("t-color-" + row.tag);
            const area = p.children[1], before = String(colorA.selection);
            if (row.mode === 0) { mouseClick(area, area.width - 5, 5); compare(String(colorA.selection), "#000000"); mousePress(area, 5, 5); mouseMove(area, 5, 8); mouseRelease(area, 5, 8); compare(String(colorA.selection), "#ffffff"); }
            else if (row.mode === 1) { mouseClick(area, area.width / 2, area.height / 2 - 60); verify(String(colorA.selection) !== before); }
            else { p.scale3 = 0; const s = area.children[2].children[1].children[1]; s.track.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_End); compare(String(colorA.selection), "#ffff00"); keyClick(Qt.Key_Left, Qt.ShiftModifier); compare(Math.round(colorA.selection.g * 255), 245); keyClick(Qt.Key_Home); compare(String(colorA.selection), "#ff0000"); }
            closeColor(colorA);
        }
        function test_colorKeepsHue() { // Through black and back
            const p = openColor(colorA);
            p.hsb(0.6, 1, 0.5); p.hsb(p.hue, p.saturation, 0); p.hsb(p.hue, p.saturation, 1);
            fuzzyCompare(colorA.selection.hsvHue, 0.6, 0.01); fuzzyCompare(colorA.selection.hsvSaturation, 1, 0.01);
            closeColor(colorA);
        }
        function test_colorHex() {
            const p = openColor(colorA), input = p.children[3].children[1].input;
            input.forceActiveFocus(Qt.TabFocusReason); input.selectAll();
            keys("#34c75"); compare(String(colorA.selection), "#ff0000"); verify(p.children[3].children[1].invalid);
            keys("9"); compare(String(colorA.selection), "#34c759"); verify(!p.children[3].children[1].invalid);
            compare(p.parse("#00000080").a.toFixed(2), "0.50"); compare(p.parse("xyz"), null);
            closeColor(colorA);
        }
        function test_colorSaved() {
            const p = openColor(colorA); p.save(); p.save(); compare(colorA.savedColors.length, 1); closeColor(colorA);
        }
        function test_colorDrag() {
            const a = colorA.well, b = colorB.well, far = colorB.x - colorA.x;
            mousePress(a, 20, 14); for (let i = 1; i <= 10; i++) mouseMove(a, 20 + far * i / 10, 14); shoot("t-color-drag"); mouseRelease(a, 20 + far, 14);
            compare(String(colorB.selection), "#ff0000"); verify(!colorA.popup.visible);
        }
        function test_colorKeyboard() {
            colorA.well.forceActiveFocus(Qt.TabFocusReason);
            keyClick(Qt.Key_Space); tryVerify(() => colorA.popup.opened);
            keyClick(Qt.Key_Right); compare(colorA.panel.mode, 1); keyClick(Qt.Key_Left); compare(colorA.panel.mode, 0);
            keyClick(Qt.Key_Escape); tryVerify(() => !colorA.popup.visible); verify(colorA.well.activeFocus);
        }
        function test_eyedropper() {
            const p = openColor(colorA);
            p.eyedropperRequested();
            tryVerify(() => colorA.sampler.ready, 3000);
            const q = colorB.well.mapToItem(stage, colorB.well.width / 2, colorB.well.height / 2);
            mouseMove(stage, q.x, q.y); wait(100); shoot("t-eyedropper");
            compare(String(colorA.sampler.color), "#0000ff");
            mouseClick(stage, q.x, q.y); compare(String(colorA.selection), "#0000ff");
            wait(300); closeColor(colorA);
        }

        // Image well and code
        function test_imageWell() {
            verify(!imageWell.offer("file:///tmp/notes.txt")); verify(imageWell.problem !== "");
            verify(!imageWell.offer("https://example.com/a.png"));
            const good = "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"><rect width="10" height="10"/></svg>');
            carrier.imageSource = good; carrier.dragOn = true;
            carrier.x = 80; carrier.y = 500; wait(50); carrier.Drag.drop(); carrier.dragOn = false;
            compare(String(imageWell.source), String(carrier.imageSource)); tryCompare(imageWell, "status", Image.Ready);
            verify(imageWell.activeFocus);
            keyClick(Qt.Key_Delete); verify(imageWell.empty);
            imageWell.enabled = false; verify(!imageWell.offer(good));
        }
        function test_digits() {
            mouseClick(digits, 10, digits.height - 20);
            keys("12x3"); compare(digits.code, "123"); compare(completed.count, 0);
            keyClick(Qt.Key_Backspace); compare(digits.code, "12");
            keys("3456"); compare(completed.count, 1); compare(digits.code, "123456");
            digits.invalid = true; wait(400); shoot("t-digits");
            keyClick(Qt.Key_Backspace); verify(!digits.invalid);
            digits.take("98 76-54"); compare(digits.code, "987654"); compare(completed.count, 2);
            digits.working = true; keyClick(Qt.Key_Backspace); compare(digits.code, "987654");
        }
    }
}
