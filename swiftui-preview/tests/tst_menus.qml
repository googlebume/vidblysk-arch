import QtQuick
import QtTest
import "../kit"

TestCase {
    id: tc
    name: "Menus"; when: windowShown; width: 900; height: 600; visible: true
    property string got: ""
    property bool flag: false
    property int primary: 0
    property string named: ""
    readonly property var list: [
        { text: "Alpha", alternate: { text: "Alpha Option" } }, { text: "Beta", enabled: false }, "-",
        { text: "Gamma", items: [{ text: "One" }, { text: "Two", items: [{ text: "Deep" }] }, { text: "Three" }, { text: "Four" }, { text: "Five" }] },
        { text: "Delta" }, { text: "Flag", checked: flag, keepsOpen: true, action: () => flag = !flag },
        { palette: [{ icon: "star", text: "p1" }, { icon: "star", text: "p2", enabled: false }, { icon: "star", text: "p3" }] },
        { text: "Omega", role: "destructive" }
    ]
    SMenuButton { id: button; x: 40; y: 40; text: "Menu"; items: tc.list; onChosen: i => tc.got = i.text }
    SMenuButton { id: split; x: 200; y: 40; text: "Split"; primaryAction: () => tc.primary++; items: tc.list; onChosen: i => tc.got = i.text }
    SPopUpButton { id: pop; x: 400; y: 200; options: ["Small", "Medium", "Large"]; selection: "Medium" }
    SPopUpButton { id: years; x: 600; y: 560; options: Array.from({ length: 80 }, (x, i) => ({ text: String(1970 + i), value: 1970 + i })); selection: 2049 }
    SMenuButton { id: low; x: 40; y: 560; text: "Low"; menuOrder: "priority"; items: tc.list }
    SMenuButton { id: off; x: 300; y: 40; text: "Off"; enabled: false; items: tc.list }
    SContextMenu { id: context; x: 200; y: 300; items: [{ text: "Open" }, { text: "Hidden", hidden: true }, { text: "Delete" }]; onChosen: i => tc.got = i.text
        SButton { id: inner; text: "Target"; onTriggered: tc.primary++ } }
    SMenuBar { id: bar; x: 0; y: 0; appName: "App"; onCommand: n => tc.named = n
        commands: [{ commandMenu: "Note", items: [{ text: "Pin", shortcut: "Ctrl+Shift+P", action: () => tc.named = "pin" }] }, { commandGroup: "newItem", place: "replacing", items: [{ text: "Mine" }] }, { commandGroup: "saveItem", place: "before", items: [{ text: "Early" }] }] }
    SControlGroup { id: group; x: 40; y: 420; items: [{ text: "A", icon: "star" }, { text: "B", icon: "star", enabled: false }, { text: "C", icon: "star" }]; onChosen: i => tc.got = i.text }
    SPasteButton { id: paste; x: 400; y: 420; onPasted: t => tc.got = t }
    SCopyButton { id: copy; x: 540; y: 420; value: "copied text" }
    SCopyable { id: area; x: 40; y: 480; width: 100; height: 30; property string text: "row"; copyable: () => text; cuttable: () => { const t = text; text = ""; return t; }; pasteDestination: t => text = t; validator: t => t !== "bad" }
    SShareLink { id: share; x: 200; y: 480; item: "https://example.org/"; opensExternally: false; onShared: s => tc.named = s }
    SEditButton { id: edit; x: 400; y: 480 }
    TextInput { id: field; x: 540; y: 480; width: 80; text: "name" }
    SRenameButton { id: rename; x: 640; y: 480; target: field }
    SHelpLink { id: help; x: 800; y: 480; anchor: "topic"; onOpened: w => tc.named = w }
    STextFormattingMenu { id: format; size: 48 }

    function test_pulledRowStaysOnTheGlass() {
        Theme.slow = 1;
        button.menu.open(button); wait(600);
        const p = button.menu.panelAt(0), s = button.menu.surface, at = Qt.point(p.frame.x + 60, p.frame.y + p.cells[0].y + 10), row = p.selection;
        const out = () => { const b = row.plate, r = b.radius; return Math.max(...[[0, r], [b.width, r], [r, 0], [b.width - r, b.height]].map(c => { const q = b.mapToItem(p.glass, c[0], c[1]); return p.glass.outlineAt(q.x, q.y); })); };
        mousePress(s, at.x, at.y); wait(200);
        for (let i = 1; i < 16; i++) { mouseMove(s, at.x - i * 5, at.y); wait(12); verify(out() < 0.5, `outside by ${out()}`); }
        mouseRelease(s, at.x - 75, at.y);
        for (let i = 0; i < 20 && button.menu.isOpen; i++) { wait(12); verify(out() < 0.5, `outside by ${out()}`); }
        button.menu.close(); wait(500);
    }
    function index(menu, text, level) { return menu.panelAt(level ?? 0).cells.findIndex(c => c.item.text === text); }
    function spot(menu, text, level) { const p = menu.panelAt(level ?? 0), c = p.cells[index(menu, text, level)]; return Qt.point(p.frame.x + c.x + Math.min(20, c.w / 2), p.frame.y + c.y - p.scroll + c.h / 2); }
    function move(menu, p) { mouseMove(menu.surface, p.x, p.y); }
    function hover(menu, text, level) { const p = spot(menu, text, level); move(menu, Qt.point(p.x + 1, p.y)); move(menu, p); }
    function click(menu, text, level) { const p = spot(menu, text, level); mouseClick(menu.surface, p.x, p.y); }
    function chosen(menu) { return menu.panelAt(menu.hot.length - 1).cells[menu.hot[menu.hot.length - 1]]?.item.text ?? ""; }
    function init() { got = ""; named = ""; primary = 0; flag = false; mouseMove(tc, 890, 300); }
    function cleanup() { for (const m of [button.menu, split.menu, pop.menu, years.menu, low.menu, context.menu, bar.menu, share.menu]) m.close(); wait(230); }

    function test_clickOpensAndChooses() {
        mouseClick(button); verify(button.isOpen);
        click(button.menu, "Delta"); compare(got, "Delta"); // At once
        tryCompare(tc, "got", "Delta"); verify(!button.isOpen);
    }
    function test_pressDragRelease() {
        mousePress(button);
        let p = button.mapFromItem(null, spot(button.menu, "Alpha").x, spot(button.menu, "Alpha").y);
        mouseMove(button, p.x, p.y); compare(chosen(button.menu), "Alpha");
        p = button.mapFromItem(null, spot(button.menu, "Delta").x, spot(button.menu, "Delta").y);
        mouseMove(button, p.x, p.y); compare(chosen(button.menu), "Delta");
        mouseRelease(button, p.x, p.y); tryCompare(tc, "got", "Delta");
    }
    function test_dragOutsideCloses() { mousePress(button); mouseMove(button, 600, 300); compare(button.menu.hot[0], -1); mouseRelease(button, 600, 300); verify(!button.isOpen); compare(got, ""); }
    function test_clickOutsideCloses() { mouseClick(button); mouseClick(button.menu.surface, 230, 310); verify(!button.isOpen); compare(primary, 0); wait(230); mouseClick(inner); compare(primary, 1); }
    function test_noClicksWhileFading() { mouseClick(button); keyClick(Qt.Key_Escape); mouseClick(inner); compare(primary, 1); }
    function test_disabledItem() { mouseClick(button); hover(button.menu, "Beta"); compare(button.menu.hot[0], -1); click(button.menu, "Beta"); verify(button.isOpen); compare(got, ""); }
    function test_disabledButton() { mouseClick(off); verify(!off.isOpen); }
    function test_keyboard() {
        button.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Space); verify(button.isOpen); compare(chosen(button.menu), "Alpha");
        keyClick(Qt.Key_Down); compare(chosen(button.menu), "Gamma"); // Skips the disabled one
        keyClick(Qt.Key_Right); compare(button.menu.hot.length, 2); compare(chosen(button.menu), "One");
        keyClick(Qt.Key_Left); compare(button.menu.hot.length, 1); compare(chosen(button.menu), "Gamma");
        keyClick(Qt.Key_End); compare(chosen(button.menu), "Omega"); keyClick(Qt.Key_Down); compare(chosen(button.menu), "Omega");
        keyClick(Qt.Key_Up); compare(chosen(button.menu), "p1"); keyClick(Qt.Key_Right); compare(chosen(button.menu), "p3"); keyClick(Qt.Key_Left); compare(chosen(button.menu), "p1");
        keyClick(Qt.Key_Home); compare(chosen(button.menu), "Alpha"); keyClick(Qt.Key_Up); compare(chosen(button.menu), "Alpha");
        keyClick("d"); compare(chosen(button.menu), "Delta"); keyClick(Qt.Key_Return); tryCompare(tc, "got", "Delta");
        verify(button.activeFocus); verify(button.focusVisible);
    }
    function test_mouseLeavesNoFocusRing() { mouseClick(button); keyClick(Qt.Key_Escape); verify(button.activeFocus); verify(!button.focusVisible); }
    function test_submenuByHover() {
        mouseClick(button); hover(button.menu, "Gamma"); tryVerify(() => button.menu.hot.length === 2);
        click(button.menu, "Three", 1); tryCompare(tc, "got", "Three");
    }
    function test_diagonalIsForgiven() {
        const m = button.menu; mouseClick(button); hover(m, "Gamma"); tryVerify(() => m.hot.length === 2);
        const from = spot(m, "Gamma"), to = spot(m, "Five", 1); let crossed = false;
        for (let i = 1; i <= 20; i++) {
            const p = Qt.point(from.x + (to.x - from.x) * i / 20, from.y + (to.y - from.y) * i / 20);
            move(m, p); crossed = crossed || m.hit(p)?.level === 0 && m.hit(p).index !== index(m, "Gamma"); compare(m.hot.length, 2);
        }
        verify(crossed); compare(chosen(m), "Five");
    }
    function test_straightDownIsNotForgiven() { const m = button.menu; mouseClick(button); hover(m, "Gamma"); tryVerify(() => m.hot.length === 2); const p = spot(m, "Gamma"); move(m, Qt.point(p.x, p.y + 10)); move(m, Qt.point(p.x, p.y + 24)); compare(chosen(m), "Delta"); compare(m.hot.length, 1); }
    function test_waitingOnTheWaySettles() { const m = button.menu; mouseClick(button); hover(m, "Gamma"); tryVerify(() => m.hot.length === 2); const p = spot(m, "Gamma"); move(m, Qt.point(p.x + 40, p.y + 20)); compare(m.hot.length, 2); tryVerify(() => m.hot.length === 1); compare(chosen(m), "Delta"); }
    function test_keepsOpen() { mouseClick(button); click(button.menu, "Flag"); compare(flag, true); verify(button.isOpen); compare(button.menu.panelAt(0).cells[index(button.menu, "Flag")].item.checked, true); click(button.menu, "Flag"); compare(flag, false); }
    function test_option() { mouseClick(button); keyPress(Qt.Key_Alt); verify(button.menu.option); hover(button.menu, "Alpha"); keyPress(Qt.Key_Alt); keyClick(Qt.Key_Return, Qt.AltModifier); tryCompare(tc, "got", "Alpha Option"); keyRelease(Qt.Key_Alt); }
    function test_split() {
        mouseClick(split, 10, 10); compare(primary, 1); verify(!split.isOpen);
        mouseClick(split, split.width - 6, 10); verify(split.isOpen); compare(primary, 1); keyClick(Qt.Key_Escape); wait(230);
        mousePress(split, 10, 10); tryCompare(split, "isOpen", true); mouseRelease(split, 10, 10); compare(primary, 1); verify(split.isOpen); keyClick(Qt.Key_Escape); wait(230);
        keyClick(Qt.Key_Space); compare(primary, 2); keyClick(Qt.Key_Down); verify(split.isOpen);
    }
    function test_popUp() {
        mouseClick(pop); verify(pop.menu.isOpen); compare(chosen(pop.menu), "Medium");
        const s = spot(pop.menu, "Medium"); fuzzyCompare(s.y, pop.y + pop.height / 2, 1); // Exactly over the button
        const f = pop.menu.panelAt(0).frame; verify(f.x <= pop.x && f.x + f.w >= pop.x + pop.width);
        keyClick(Qt.Key_Down); keyClick(Qt.Key_Down); keyClick(Qt.Key_Return); tryCompare(pop, "selection", "Large"); pop.selection = "Medium";
    }
    function test_longListScrolls() {
        mouseClick(years); const p = years.menu.panelAt(0);
        verify(p.maxScroll > 0); compare(p.scroll, p.maxScroll); verify(p.frame.y >= 8 && p.frame.y + p.frame.h <= tc.height - 8 + 1);
        keyClick(Qt.Key_Home); compare(p.scroll, 0); keyClick("2"); keyClick("0"); keyClick("2"); keyClick("6");
        compare(chosen(years.menu), "2026"); const c = p.cells[years.menu.hot[0]]; verify(c.y >= p.scroll && c.y + c.h <= p.scroll + p.frame.h);
        const before = p.scroll; mouseWheel(years.menu.surface, p.frame.x + 20, p.frame.y + 200, 0, -120); verify(p.scroll > before);
        move(years.menu, Qt.point(p.frame.x + 20, p.frame.y + 200)); move(years.menu, Qt.point(p.frame.x + 20, p.frame.y + 10)); const at = p.scroll; wait(200); verify(p.scroll < at); // The arrow
    }
    function test_opensUpByPriority() { mouseClick(low); const f = low.menu.panelAt(0).frame; verify(f.y + f.h <= low.y); compare(low.menu.panelAt(0).cells[low.menu.panelAt(0).cells.length - 1].item.text, "Alpha"); }
    function test_contextMenu() {
        mouseClick(inner); compare(primary, 1); verify(!context.isOpen);
        mouseClick(inner, 10, 10, Qt.RightButton); verify(context.isOpen); compare(index(context.menu, "Hidden"), -1);
        click(context.menu, "Delete"); tryCompare(tc, "got", "Delete"); wait(230);
        inner.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_F10, Qt.ShiftModifier); verify(context.isOpen); compare(chosen(context.menu), "Open");
    }
    function test_menuBarStructure() {
        compare(bar.menus.map(m => m.title).join(), "App,Файл,Правка,Перегляд,Note,Вікно,Довідка"); // Format has no items, so it is not there
        const file = bar.menus[1].items.map(s => s.items[0].text); compare(file[0], "Mine"); compare(file[1], "Early");
    }
    function test_menuBarMoves() {
        const title = i => { for (const c of bar.children) for (const t of c.children) if (t.entry && t.index === i) return t; };
        mouseClick(title(1)); compare(bar.current, 1);
        const t = title(2), p = t.mapToItem(null, t.width / 2, t.height / 2); move(bar.menu, Qt.point(p.x - 2, p.y)); move(bar.menu, p); compare(bar.current, 2); verify(bar.menu.isOpen);
        keyClick(Qt.Key_Right); compare(bar.current, 3); keyClick(Qt.Key_Left); keyClick(Qt.Key_Left); compare(bar.current, 1); compare(chosen(bar.menu), "Mine");
        mouseClick(bar.menu.surface, 700, 300); compare(bar.current, -1);
        const f = title(1); mousePress(f); const q = f.mapFromItem(null, p.x, p.y); mouseMove(f, q.x, q.y); compare(bar.current, 2); mouseRelease(f, q.x, q.y); verify(bar.menu.isOpen);
    }
    function test_menuBarOverflow() {
        bar.width = 200; const last = bar.titled[bar.titled.length - 1]; compare(last.title, "»"); compare(last.items.length + bar.titled.length - 1, bar.menus.length);
        bar.show(bar.titled.length - 1, true); keyClick(Qt.Key_Right); compare(bar.menu.hot.length, 2); bar.menu.close(); bar.width = 900; compare(bar.titled.length, bar.menus.length);
    }
    function test_shortcuts() { bar.forceActiveFocus(); keyClick("p", Qt.ControlModifier | Qt.ShiftModifier); compare(named, "pin"); compare(bar.flashed, 4); keyClick("s", Qt.ControlModifier); compare(named, "save"); }
    function test_controlGroup() {
        mouseClick(group, 10, 10); compare(got, "A"); got = ""; mouseClick(group, group.width / 2, 10); compare(got, ""); mouseClick(group, group.width - 10, 10); compare(got, "C");
        keyClick(Qt.Key_Left); got = ""; keyClick(Qt.Key_Space); compare(got, "A"); // Skips the disabled one
        got = ""; mousePress(group, 10, 10); mouseMove(group, 10, 120); mouseRelease(group, 10, 120); compare(got, "");
    }
    function test_clipboard() {
        mouseClick(copy); verify(copy.done); tryCompare(paste, "enabled", true); mouseClick(paste); compare(got, "copied text");
        area.text = "row"; area.forceActiveFocus(); keyClick(Qt.Key_C, Qt.ControlModifier); keyClick(Qt.Key_X, Qt.ControlModifier); compare(area.text, ""); keyClick(Qt.Key_V, Qt.ControlModifier); compare(area.text, "row");
        area.text = "bad"; area.copy(); area.text = "x"; verify(!area.paste()); compare(area.text, "x");
    }
    function test_small() {
        mouseClick(share); click(share.menu, "Копіювати посилання"); tryCompare(tc, "named", "copy"); mouseClick(paste); compare(got, "https://example.org/");
        const w = edit.width; mouseClick(edit); verify(edit.isEditing); compare(edit.width, w); mouseClick(edit); verify(!edit.isEditing);
        mouseClick(rename); verify(field.activeFocus); compare(field.selectedText, "name"); mouseClick(help); compare(named, "topic");
        verify(!format.items[0].items.find(i => i.text === "Більший").enabled); format.items[1].items[1].action(); compare(format.alignment, "center"); verify(format.items[1].items[1].checked);
    }
}
