import QtQuick
import QtTest
import "../kit"

TestCase { // What is only made when it is needed, and bindings that outlive the user
    id: t
    name: "Light"; when: windowShown; width: 700; height: 640; visible: true
    property var model: ({})
    property var log: []
    property bool follows: true
    Rectangle { anchors.fill: parent; color: Theme.groupedBg }
    Component { id: factory; Item { width: 700; height: 640 } }
    function make(source, props) { const item = Qt.createQmlObject(`import QtQuick\nimport "../kit"\n${source}`, t, "made.qml"); for (const k in props ?? {}) item[k] = props[k]; return item; }
    function all(item, pick) { let list = pick(item) ? [item] : []; for (const c of Array.from(item?.children ?? [])) list = list.concat(all(c, pick)); return list; }
    function cells(menu) { return all(menu.surface, i => i.cell !== undefined && i.usable !== undefined); }
    function init() { failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/); follows = true; log = []; }
    function cleanup() { Theme.slow = 1; Theme.reduceMotion = false; mouseMove(t, 690, 630); wait(20); }

    // ---- Memory
    function test_menuOnlyWhileOpen() {
        const b = make(`SPopUpButton { x: 40; y: 60; options: ["Alpha", "Beta", "Gamma"]; selection: "Beta" }`), m = b.menu;
        verify(!m.made); compare(m.surface, m); verify(!m.surface.visible); compare(m.panelAt(0), null); compare(m.items.length, 0);
        for (let i = 0; i < 3; i++) {
            mouseClick(b); verify(m.isOpen && m.made); compare(m.items.length, 3); compare(cells(m).length, 3); compare(m.hot[0], i ? 2 : 1);
            keyClick(Qt.Key_End); keyClick(Qt.Key_Return); compare(b.selection, "Gamma"); verify(!m.isOpen); verify(m.made, "the glass goes back first");
            tryVerify(() => !m.made, 3000); compare(m.items.length, 0);
        }
        mouseClick(b); m.close(); mouseClick(b); wait(700); verify(m.isOpen && m.made, "opened again while it was leaving"); keyClick(Qt.Key_Escape); tryVerify(() => !m.made, 3000);
        Theme.reduceMotion = true; mouseClick(b); wait(200); verify(m.panelAt(0).glass.presence > 0.99); m.close(); tryVerify(() => !m.made, 3000); b.destroy();
    }
    function test_longMenu() { // 159 languages
        const names = Array.from({ length: 159 }, (x, i) => `Language ${i}`);
        const b = make(`SPopUpButton { x: 40; y: 300; selection: "Language 80" }`, { options: names }), m = b.menu, at = Date.now();
        mouseClick(b); const took = Date.now() - at; verify(took < 150, `opens in ${took} ms`); wait(400);
        const p = m.panelAt(0), made = cells(m).length; verify(made < 40, `${made} rows for 159`); compare(p.cells.length, 159);
        const seen = () => cells(m).filter(c => c.y + c.height > p.scroll && c.y < p.scroll + p.frame.h).map(c => Number(c.item.text.slice(9))).sort((a, b) => a - b);
        const whole = what => { const s = seen(), n = Math.floor(p.frame.h / p.lineHeight); verify(s.length >= n - 1, `${what}: ${s.length} of ${n}`); for (let i = 1; i < s.length; i++) compare(s[i], s[i - 1] + 1, what); };
        whole("opened"); verify(seen().includes(80)); compare(cells(m).filter(c => c.hot).map(c => c.item.text).join(), "Language 80");
        for (let i = 0; i < 30; i++) { mouseWheel(m.surface, p.frame.x + 20, p.frame.y + 200, 0, i < 12 ? 360 : -240); whole("wheel " + i); }
        keyClick(Qt.Key_End); whole("end"); verify(seen().includes(158)); keyClick(Qt.Key_Home); whole("home"); verify(seen().includes(0));
        for (let i = 0; i < 40; i++) keyClick(Qt.Key_Down);
        whole("down"); compare(cells(m).filter(c => c.hot).map(c => c.item.text).join(), "Language 40"); keyClick(Qt.Key_Return); compare(b.selection, "Language 40"); b.destroy();
    }
    function test_fieldsWait() {
        const s = make(`SSearchField { x: 40; y: 40; recents: ["one", "two"] }`); compare(s.popup, null); verify(!s.isPresented);
        s.present(); verify(s.isPresented); compare(s.popup.items.length, 5); keyClick(Qt.Key_Down); keyClick(Qt.Key_Return); compare(s.text, "one"); verify(!s.isPresented); s.destroy();
        const e = make(`STextEditor { x: 40; y: 40; text: "one two one" }`); compare(e.finder, null); e.input.forceActiveFocus(); keyClick(Qt.Key_F, Qt.ControlModifier);
        tryVerify(() => e.finder?.queryField.input.activeFocus); keyClick(Qt.Key_O); compare(e.matches.length, 3); keyClick(Qt.Key_Escape); e.destroy();
        const f = make(`STextField { x: 40; y: 40; text: "word" }`), n = all(f, i => true).length; verify(!f.menuOpen); mouseClick(f, 30, 10, Qt.RightButton); verify(f.menuOpen); keyClick(Qt.Key_Escape); verify(!f.menuOpen);
        f.selectAll(); mouseClick(f, 30, 10, Qt.RightButton); for (let i = 0; i < 4; i++) keyClick(Qt.Key_Up); keyClick(Qt.Key_Return); verify(!f.menuOpen); f.destroy();
        const c = make(`SComboBox { x: 40; y: 40; options: ["Kyiv", "Lviv"] }`); verify(!c.isPresented); c.input.forceActiveFocus(); keyClick(Qt.Key_K); compare(c.text, "kyiv"); keyClick(Qt.Key_Down); verify(c.isPresented); keyClick(Qt.Key_Escape); verify(!c.isPresented); c.destroy();
    }
    function test_restIsPlain_data() { return [{ tag: "light", dark: false }, { tag: "dark", dark: true }]; }
    function test_restIsPlain(d) { // The liquid comes and goes without a jump in the picture
        const was = Theme.dark; Theme.dark = d.dark;
        const s = make(`SSlider { x: 40; y: 40; width: 240; value: 0.4 }`), w = make(`SToggle { x: 40; y: 100; toggleStyle: "switch"; isOn: true }`), n = make(`SSlider { x: 40; y: 140; width: 240; from: -1; neutralValue: 0; value: 0.5 }`); wait(500);
        const shot = () => { const im = grabImage(t), l = []; for (let y = 30; y < 175; y += 1) for (let x = 30; x < 290; x += 3) l.push(im.pixel(x, y)); return l; };
        verify(!s.liquidTrack && !w.liquidTrack && !n.liquidTrack); const plain = shot();
        for (const c of [s, w, n]) c.pour(); verify(s.liquidTrack && w.liquidTrack && n.liquidTrack); const wet = shot();
        let worst = 0, many = 0; plain.forEach((c, i) => { const e = Math.max(Math.abs(c.r - wet[i].r), Math.abs(c.g - wet[i].g), Math.abs(c.b - wet[i].b)); worst = Math.max(worst, e); if (e > 0.06) many++; });
        verify(many < 40, `${many} points differ, at most ${worst.toFixed(2)}`);
        for (const c of [s, w, n]) c.dry(); verify(!s.liquidTrack && !w.liquidTrack && !n.liquidTrack);
        mouseClick(w, w.width - 10, w.height / 2); verify(w.liquidTrack); tryVerify(() => !w.liquidTrack, 4000); s.value = 0.9; tryVerify(() => s.liquidTrack, 1000); tryVerify(() => !s.liquidTrack, 4000);
        for (let i = 0; i < 20; i++) { s.value -= 0.002; wait(16); verify(!s.liquidTrack, "not for playback"); }
        for (const c of [s, w, n]) c.destroy(); Theme.dark = was;
    }
    function test_segmentsKnowTheirWidth() {
        const p = make(`SPicker { x: 20; y: 20; pickerStyle: "segmented"; options: ["Short", "A much longer label", { icon: "star", text: "With an icon" }]; selection: "Short" }`), v = p.view, first = v.implicitWidth, seen = [first];
        verify(first > 300, "at once " + first); v.implicitWidthChanged.connect(() => seen.push(v.implicitWidth)); wait(300); compare(seen.length, 1, seen.join());
        const cut = make(`SPicker { x: 20; y: 80; width: 150; pickerStyle: "segmented"; options: ["Short", "A much longer label", { icon: "star", text: "With an icon" }]; selection: "Short" }`); wait(200); compare(cut.view.implicitWidth, first, "of the whole label"); compare(cut.width, 150);
        cut.width = 400; wait(100); compare(cut.view.implicitWidth, first); p.destroy(); cut.destroy();
    }

    // ---- Bindings
    function test_bindingStays_data() {
        const click = (x, y) => c => mouseClick(c, x < 0 ? c.width + x : x, y ?? c.height / 2);
        return [
            { tag: "toggle", source: `SToggle { isOn: t.model.v; onToggled: on => t.put(on) }`, prop: "isOn", from: false, by: true, then: false, act: click(6) },
            { tag: "switch", source: `SToggle { toggleStyle: "switch"; isOn: t.model.v; onToggled: on => t.put(on) }`, prop: "isOn", from: false, by: true, then: false, act: click(30) },
            { tag: "slider", source: `SSlider { width: 200; step: 0.25; value: t.model.v; onEdited: v => t.put(v) }`, prop: "value", from: 0, by: 1, then: 0.25, act: click(-3, 11) },
            { tag: "stepper", source: `SStepper { value: t.model.v; to: 10; onEdited: v => t.put(v) }`, prop: "value", from: 1, by: 2, then: 7, act: c => mouseClick(c, c.width - 8, c.height / 2 - 5) },
            { tag: "rating", source: `SRatingIndicator { value: t.model.v; editable: true; onEdited: v => t.put(v) }`, prop: "value", from: 0, by: 1, then: 3, act: click(4) },
            { tag: "text", source: `STextField { text: t.model.v; onEdited: t.put(text) }`, prop: "text", from: "", by: "x", then: "other", act: c => { c.input.forceActiveFocus(); keyClick(Qt.Key_X); } },
            { tag: "clear", source: `STextField { clearButton: true; text: t.model.v; onEdited: t.put(text) }`, prop: "text", from: "abc", by: "", then: "other", act: c => c.clear() },
            { tag: "search", source: `SSearchField { text: t.model.v; onTextChanged: t.put(text) }`, prop: "text", from: "a", by: "", then: "other", act: c => { c.input.forceActiveFocus(); keyClick(Qt.Key_Escape); } },
            { tag: "editor", source: `STextEditor { text: t.model.v; onEdited: t.put(text) }`, prop: "text", from: "", by: "x", then: "other", act: c => { c.input.forceActiveFocus(); keyClick(Qt.Key_X); } },
            { tag: "combo", source: `SComboBox { options: ["Kyiv", "Lviv"]; text: t.model.v; onEdited: t.put(text); onChosen: o => t.put(o) }`, prop: "text", from: "", by: "Lviv", then: "Kyiv", act: c => { c.input.forceActiveFocus(); c.open(); keyClick(Qt.Key_End); keyClick(Qt.Key_Down); keyClick(Qt.Key_Down); keyClick(Qt.Key_Return); } },
            { tag: "number", source: `STextField { format: "integer"; value: t.model.v; onCommitted: t.put(value) }`, prop: "value", from: 0, by: 5, then: 12, text: "12", act: c => { c.input.forceActiveFocus(); c.selectAll(); keyClick(Qt.Key_5); keyClick(Qt.Key_Return); } },
            { tag: "segmented", source: `SPicker { pickerStyle: "segmented"; options: ["a", "b"]; selection: t.model.v; onPicked: tag => t.put(tag) }`, prop: "selection", from: "a", by: "b", then: "a", act: click(-10) },
            { tag: "many", source: `SPicker { pickerStyle: "segmented"; multiple: true; options: ["a", "b"]; selections: t.model.v; onPicked: t.put(selections) }`, prop: "selections", from: ["a"], by: ["a", "b"], then: ["b"], act: click(-10) },
            { tag: "popup button", source: `SPopUpButton { options: ["a", "b"]; selection: t.model.v; onActivated: v => t.put(v) }`, prop: "selection", from: "a", by: "b", then: "a", act: c => { c.forceActiveFocus(); keyClick(Qt.Key_Down); keyClick(Qt.Key_Down); keyClick(Qt.Key_Return); } },
            { tag: "list", source: `SList { width: 200; height: 120; rows: [{ id: "a", title: "A" }, { id: "b", title: "B" }]; selection: t.model.v; onSelectionChanged: t.put(selection) }`, prop: "selection", from: ["a"], by: ["b"], then: ["a"], act: c => { c.forceActiveFocus(); c.pick("b"); } },
            { tag: "table", source: `STable { width: 300; height: 160; columns: [{ id: "n", title: "N" }]; rows: [{ id: "a", n: "A" }, { id: "b", n: "B" }]; selection: t.model.v; onSelectionChanged: t.put(selection) }`, prop: "selection", from: ["a"], by: ["b"], then: ["a"], act: c => c.list.pick("b") },
            { tag: "grid", source: `SCollectionGrid { width: 300; height: 200; items: [{ id: "a" }, { id: "b" }]; selection: t.model.v; onSelectionChanged: t.put(selection) }`, prop: "selection", from: ["a"], by: ["b"], then: ["a"], act: c => c.pick("b") },
            { tag: "date", source: `SDatePicker { selection: t.model.v; onEdited: v => t.put(v) }`, prop: "selection", from: new Date(2026, 0, 1), by: new Date(2026, 4, 5), then: new Date(2026, 6, 7), act: c => c.put(new Date(2026, 4, 5)) },
            { tag: "color", source: `SColorPicker { selection: t.model.v; onEdited: v => t.put(v) }`, prop: "selection", from: "#ff0000", by: "#00ff00", then: "#0000ff", act: c => c.put("#00ff00") },
            { tag: "scopes", source: `SSearchScopes { scopes: ["a", "b"]; selection: t.model.v; onPicked: i => t.put(i) }`, prop: "selection", from: 0, by: 1, then: 0, act: click(-10) }
        ];
    }
    function put(v) { log.push(v); if (follows && !same(model.v, v)) model = { v: v }; }
    function same(a, b) { return a instanceof Date ? a.getTime() === b.getTime() : Array.isArray(b) ? Array.from(a).join() === b.join() : typeof b === "string" && b[0] === "#" ? Qt.colorEqual(a, b) : a === b; }
    function test_bindingStays(d) {
        for (const with_ of [true, false]) {
            follows = with_; model = { v: d.from }; log = [];
            const c = make(d.source, { x: 30, y: 30 }); wait(50); verify(same(c[d.prop], d.from), "start " + c[d.prop]); log = [];
            d.act(c); verify(same(c[d.prop], d.by), `the user: ${c[d.prop]}`); verify(log.length > 0, "told"); verify(same(log[log.length - 1], d.by));
            wait(400); verify(same(c[d.prop], d.by), `stays: ${c[d.prop]}`); // Even when the page did not write it down
            if (with_) { model = { v: d.then }; verify(same(c[d.prop], d.then), `the model is still heard: ${c[d.prop]}`); if (d.text) compare(c.text, d.text); model = { v: d.from }; verify(same(c[d.prop], d.from)); }
            c.destroy(); wait(30);
        }
    }
    function test_pageKnowsBetter() { // It takes the value and makes another one of it
        model = { v: 3 }; const f = make(`STextField { x: 30; y: 30; format: "integer"; value: t.model.v; onCommitted: t.model = { v: Math.min(10, value) } }`); f.input.forceActiveFocus(); f.selectAll(); keyClick(Qt.Key_9); keyClick(Qt.Key_9); compare(f.value, 99); keyClick(Qt.Key_Return); compare(f.value, 10); compare(f.text, "10"); model = { v: 4 }; compare(f.text, "4"); f.destroy();
        model = { v: ["a"] }; const p = make(`SPicker { x: 30; y: 30; pickerStyle: "segmented"; multiple: true; options: ["a", "b", "c"]; selections: t.model.v; onPicked: t.model = { v: ["c"] } }`); wait(50); mouseClick(p, p.width / 2, 10); compare(p.selections.join(), "c"); p.destroy();
        const old = make(`SToggle { x: 30; y: 30; isOn: t.model.v === true; onToggled: on => { t.model = { v: on }; isOn = Qt.binding(() => t.model.v === true); } }`); mouseClick(old, 6, 8); verify(old.isOn); model = { v: false }; verify(!old.isOn, "a page that binds again by itself"); old.destroy();
        const n = make(`STextField { x: 30; y: 30; format: "integer"; value: null }`); n.input.forceActiveFocus(); keyClick(Qt.Key_A); keyClick(Qt.Key_Return); compare(n.text, "a", "what is wrong stays to be corrected"); verify(n.invalid); n.destroy();
    }

    // ---- Wishes
    function test_searchKeys() {
        const s = make(`SSearchField { x: 40; y: 40; icon: "tune"; property var seen: []; property bool takes: true; onKeyPressed: event => { seen.push(event.key); if (takes && (event.key === Qt.Key_Down || event.key === Qt.Key_Escape)) event.accepted = true; } }`);
        compare(all(s, i => i.name === "tune" && i.visible).length, 1); s.text = "ab"; s.input.forceActiveFocus(); keyClick(Qt.Key_Down); keyClick(Qt.Key_Escape); compare(s.seen.join(), [Qt.Key_Down, Qt.Key_Escape].join()); compare(s.text, "ab", "the page has it"); s.takes = false; keyClick(Qt.Key_Escape); compare(s.text, ""); s.destroy();
    }
    function test_opaquePopup() {
        const glass = d => all(d.popup.contentItem, i => i.opaque !== undefined && i.backdrop !== undefined)[0];
        for (const c of ["SDatePicker { datePickerStyle: \"compact\"", "SColorPicker {"]) { const d = make(`${c}; x: 40; y: 40; opaque: true }`.replace("{;", "{")); d.popup.open(); verify(glass(d).opaque); d.opaque = false; verify(!glass(d).opaque); d.popup.close(); wait(250); d.destroy(); }
    }
    function test_symbolStyle() { const s = make(`SSymbolEffect { x: 40; y: 40; name: "star"; style: Text.Outline; styleColor: "#00ff00" }`); const i = all(s, i => i.name === "star" && i.styleColor !== undefined && i !== s)[0]; compare(i.style, Text.Outline); verify(Qt.colorEqual(i.styleColor, "#00ff00")); s.destroy(); }
    function test_table() {
        ignoreWarning(/none.png/);
        const c = make(`STable { x: 10; y: 10; width: 500; height: 200; asynchronousImages: false; animateChanges: false; columns: [{ id: "a", title: "A", flexible: true, minWidth: 100, image: () => "none.png" }, { id: "b", title: "B", width: 120 }, { id: "c", title: "C", width: 80 }]; rows: [{ id: "1", a: "x", b: "y" }, { id: "2", a: "z", b: "w" }] }`); wait(100);
        const sum = () => c.widthOf("a") + c.widthOf("b") + c.widthOf("c") + c.sideInset * 2; fuzzyCompare(sum(), c.flick.width, 1); c.width = 600; fuzzyCompare(sum(), c.flick.width, 1); c.width = 260; compare(c.widthOf("a"), 100);
        c.width = 500; c.setColumnHidden("c", true); fuzzyCompare(sum() - c.widthOf("c"), c.flick.width, 1); c.setColumnWidth("a", 150); compare(c.widthOf("a"), 150); c.customization = { order: [], hidden: {}, widths: {} }; fuzzyCompare(sum(), c.flick.width, 1);
        const im = all(c, i => i instanceof Image && i.visible); verify(im.length > 0); verify(im.every(i => !i.asynchronous));
        const y = id => all(c, i => i.modelData !== undefined && i.visible); c.rows = [{ id: "2", a: "z", b: "w" }, { id: "1", a: "x", b: "y" }]; verify(!c.list.animateChanges); c.destroy();
    }
    function test_paletteTips() {
        const p = make(`SPicker { x: 40; y: 40; pickerStyle: "palette"; options: [{ color: "#ff0000", text: "Red", value: 1 }, { color: "#0000ff", text: "Blue", value: 2 }]; selection: 1 }`); wait(50);
        const cell = all(p, i => i.modelData?.text === "Blue" && i.swatch)[0]; mouseMove(cell, 8, 8); mouseMove(cell, 9, 9); tryVerify(() => all(Window.window.contentItem, i => i.quiet !== undefined && i.shown && i.text === "Blue").length === 1, 2500); mouseMove(t, 600, 600); p.destroy();
    }

    // ---- Faults
    function test_tipGoesWithItsRow() { // «Value is null» when a list drops a row under the pointer
        const l = make(`Item { width: 300; height: 300; property var list: [1, 2, 3, 4]; Column { Repeater { model: parent.parent.list; SButton { required property int index; text: "Row " + index; SHelpTag { text: "Tip"; delay: 10 } } } } }`);
        for (let i = 0; i < 12; i++) { mouseMove(l, 20, 20 + (i % 3) * 20); wait(40); l.list = Array.from({ length: 1 + i % 4 }, (x, k) => k); gc(); wait(10); }
        l.destroy(); wait(20); gc(); wait(20);
    }
    function test_chartStandsStill() { const c = make(`SChart { width: 300; height: 180; animateChanges: false; property var d: [{ x: "a", y: 1 }]; SBarMark { data: c0.d; x: "x"; y: "y" } id: c0 }`); wait(100); c.d = [{ x: "a", y: 9 }]; wait(20); compare(c.bars.length, 1); const h = c.bars[0].h; wait(200); compare(c.bars[0].h, h); compare(all(c, i => i.requestPaint !== undefined).length, 0, "no canvas without a cloud"); c.destroy(); }
    function test_chartWithoutModel() {
        const c = make(`SChart { width: 300; height: 180; property var data1: [{ x: "a", y: 1 }, { x: "b", y: 3 }]; SBarMark { data: c0.data1; x: "x"; y: "y" } id: c0 }`); wait(100);
        for (const d of [[], [{ x: "a", y: NaN }], [{ x: "a" }], [{ x: "a", y: 1 }], []]) { c.data1 = d; wait(30); c.stopTitle(undefined); c.stopText(null); c.valueText(undefined); } const m = c.model; c.model = null; compare(c.stopTitle({ value: 1, rows: [] }), ""); compare(c.valueText({ value: 1 }), ""); c.model = m; c.destroy();
    }
    function test_labelNeverBlank_data() { return [{ tag: "menu button", source: `SMenuButton { x: 60; y: 80; text: "HHHHHHHH"; items: ["-", { text: "One" }, { text: "Two" }] }` }, { tag: "pop-up", source: `SPopUpButton { x: 60; y: 80; options: ["HHHHHHHH", "Two"]; selection: "HHHHHHHH" }` }]; }
    function test_labelNeverBlank(d) {
        const b = make(d.source), ink = () => { const im = grabImage(t); let n = 0; for (let x = 66; x < 60 + b.width - 24; x++) for (let y = 82; y < 78 + b.height; y++) { const p = im.pixel(x, y), q = im.pixel(62 + 0, 80 + b.height / 2); if (Math.abs(p.r - q.r) + Math.abs(p.g - q.g) + Math.abs(p.b - q.b) > 0.6) n++; } return n; };
        wait(150); const rest = ink(); verify(rest > 40, "" + rest); mousePress(b); const l = []; for (let i = 0; i < 6; i++) { l.push(ink()); wait(8); } mouseRelease(b);
        verify(l.slice(0, 4).every(n => n > rest * 0.5), `${rest}: ${l}`); b.menu?.close(); wait(500); b.destroy();
    }
    function test_comeAndGo_data() { return [`SIcon { name: "star" }`, `STextField { clearButton: true; showsStatus: true; working: true; submitButton: true }`, `SSearchField { recents: ["a"] }`, `SSecureField {}`, `STextEditor { text: "a a" }`, `SComboBox { options: ["a"] }`, `SPopUpButton { options: ["a", "b"]; selection: "a" }`, `SMenuButton { text: "m"; items: [{ text: "a", items: [{ text: "b" }] }] }`,
        `SToggle { toggleStyle: "switch" }`, `SToggle {}`, `SSlider { width: 100 }`, `SPicker { pickerStyle: "segmented"; options: ["a", "b"]; selection: "a" }`, `SPicker { pickerStyle: "palette"; options: [{ color: "#ff0000", text: "Red" }]; selection: "Red" }`, `SDatePicker {}`, `SColorPicker {}`, `SSymbolEffect { name: "star"; isActive: true }`,
        `STable { columns: [{ id: "a", title: "A", flexible: true }]; rows: [{ id: "1", a: "x" }] }`, `SList { width: 200; height: 100; rows: [{ id: "1", title: "x" }] }`, `SChart { width: 200; height: 100; SBarMark { data: [{ x: "a", y: 1 }]; x: "x"; y: "y" } }`, `SHelpTag { text: "tip" }`].map(source => ({ tag: source.slice(0, 34), source })); }
    function test_comeAndGo(d) { // Made and destroyed, at rest and in the middle of what it does, with the garbage collector in between
        for (let i = 0; i < 24; i++) {
            const c = make(d.source, { x: 60, y: 60 }); if (i % 3) wait(5);
            if (i % 2) { mousePress(c, 5, 8); mouseMove(c, 12, 8); if (c.input?.forceActiveFocus) mouseClick(c, 8, 8, Qt.RightButton); if (i % 4 === 1) { wait(12); mouseRelease(c, 12, 8); } }
            if (i % 6 === 5) wait(60);
            c.destroy(); if (i % 2) wait(0); gc(); wait(i % 5 ? 1 : 30); if (i % 4 === 3) mouseRelease(t, 1, 1);
        }
        wait(300); gc(); wait(50);
    }
}
