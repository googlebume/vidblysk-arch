import QtQuick
import QtTest
import "../kit"

TestCase {
    id: test
    name: "TextInput"; when: windowShown; width: 900; height: 700; visible: true
    readonly property string shots: "/tmp/swiftui-preview/text/"
    Rectangle { id: back; anchors.fill: parent; color: Theme.windowBg }
    QtObject { id: spy; property int n: 0; property string last }
    STextField { id: first; x: 20; y: 20; title: "First"; clearButton: true; onSubmitted: spy.n++ }
    STextField { id: mail; x: 260; y: 20; title: "Mail"; validator: t => t.includes("@") ? "" : "no @" }
    STextField { id: money; x: 500; y: 20; title: "Money"; format: "currency"; minimum: 0; maximum: 5000; numberLocale: Qt.locale("uk_UA") }
    STextField { id: whole; x: 720; y: 20; width: 150; title: "Whole"; format: "integer"; value: 7; minimum: 1; numberLocale: Qt.locale("en_US") }
    STextField { id: tall; x: 20; y: 90; axis: "vertical"; lineLimit: [1, 3]; title: "Tall"; onSubmitted: spy.n++ }
    STextField { id: off; x: 260; y: 90; title: "Off"; text: "x"; enabled: false }
    STextField { id: locked; x: 500; y: 90; title: "Locked"; text: "abc"; readOnly: true; clearButton: true }
    SSecureField { id: secret; x: 720; y: 90; width: 150; title: "Secret" }
    SComboBox { id: combo; x: 20; y: 200; title: "City"; options: ["Kyiv", "Lviv", "Lutsk", "Odesa"]; onChosen: o => spy.last = o }
    STokenField { id: tokens; x: 260; y: 200; width: 400; title: "To"; suggestions: ["Anna", "Andrii", "Bohdan"]; onChanged: spy.n++ }
    STextEditor { id: editor; x: 20; y: 300; width: 420; height: 180; title: "Note"; prompt: "Write" }
    SLink { id: link; x: 480; y: 300; text: "Docs"; destination: "https://example.com"; openURL: u => { spy.last = String(u); return true; } }
    SFieldSelectableText { id: useful; x: 480; y: 340; width: 300; text: "Serial 42-17 end" }
    SFieldExpandableText { id: more; x: 480; y: 380; width: 200; lineLimit: 2; text: "one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen" }

    function type(s: string): void { for (const c of s) keyClick(c); }
    function picture(name: string): void { wait(450); const i = grabImage(test); try { i.save(shots + name + ".png"); } catch (e) {} } // The folder is temporary: without it only the picture is lost
    function init(): void {
        spy.n = 0; spy.last = "";
        for (const f of [first, mail, tall, secret, combo]) { f.text = ""; f.touched = false; f.dirty = false; }
        money.value = null; money.text = ""; money.touched = false; whole.value = 7;
        tokens.tokens = []; tokens.input.text = ""; editor.findPresented = false; editor.query = ""; editor.text = ""; editor.batches = [];
        back.forceActiveFocus(); Theme.dark = true;
        more.isExpanded = false;
    }
    function test_typeAndSubmit(): void {
        mouseClick(first, 40, 12);
        verify(first.input.activeFocus); verify(first.frame.focused);
        type("hello"); compare(first.text, "hello");
        keyClick(Qt.Key_Return); compare(spy.n, 1);
        first.text = "set"; compare(first.input.text, "set");
    }
    function test_clear(): void {
        first.text = "abc";
        const x = first.width - 14, before = first.input.width;
        mousePress(first, x, 14); mouseMove(first, x, 80); mouseRelease(first, x, 80); compare(first.text, "abc"); // Dragged out
        mouseClick(first, x, 14); compare(first.text, ""); verify(first.input.activeFocus);
        compare(first.input.width, before); // Nothing moved
        keyClick(Qt.Key_Z, Qt.ControlModifier); compare(first.text, "abc");
    }
    function test_wordKeys(): void {
        first.forceActiveFocus(); type("one two");
        keyClick(Qt.Key_Left, Qt.AltModifier); compare(first.input.cursorPosition, 4);
        keyClick(Qt.Key_Left, Qt.AltModifier | Qt.ShiftModifier); compare(first.input.selectedText, "one ");
        keyClick(Qt.Key_Right, Qt.MetaModifier); compare(first.input.cursorPosition, 7);
        keyClick(Qt.Key_Backspace, Qt.AltModifier); compare(first.text, "one ");
        keyClick(Qt.Key_Backspace, Qt.MetaModifier); compare(first.text, "");
    }
    function test_validation(): void {
        const h = mail.height;
        mail.forceActiveFocus(); type("olena"); verify(!mail.invalid); // Not while typing
        keyClick(Qt.Key_Tab); verify(mail.invalid); compare(mail.message, "no @"); compare(mail.height, h);
        mail.forceActiveFocus(); verify(mail.invalid && mail.frame.focused);
        picture("invalid-focused");
        keyClick(Qt.Key_End); type("@"); verify(!mail.invalid); // Gone at once
    }
    function test_tabOrder(): void {
        mouseMove(back, 880, 690); mail.text = "a@b"; first.forceActiveFocus(); keyClick(Qt.Key_Tab); compare(mail.input.selectedText, "a@b"); // As on macOS
        first.forceActiveFocus(); keyClick(Qt.Key_Tab); verify(mail.input.activeFocus);
        keyClick(Qt.Key_Backtab); verify(first.input.activeFocus);
        tall.forceActiveFocus(); keyClick(Qt.Key_Tab); compare(tall.text, ""); verify(!tall.activeFocus); verify(!off.activeFocus); verify(locked.activeFocus);
    }
    function test_numbers_data(): var { return [
        { tag: "comma", t: "1234,5", v: 1234.5 }, { tag: "dot", t: "1234.5", v: 1234.5 }, { tag: "spaces", t: "1 234,50 ₴", v: 1234.5 },
        { tag: "both", t: "1.234,5", v: 1234.5 }, { tag: "zero", t: "0", v: 0 }, { tag: "word", t: "ten", v: null }, { tag: "two marks", t: "1,2,3", v: null }, { tag: "sign only", t: "-", v: null }]; }
    function test_numbers(d): void { money.forceActiveFocus(); type(d.t.replace("₴", "")); compare(money.value, d.v); }
    function test_numberFormat(): void {
        money.forceActiveFocus(); type("1234.5"); keyClick(Qt.Key_Tab);
        compare(money.text.replace(/\s/g, " "), "1 234,50 ₴"); verify(!money.invalid);
        money.selectAll(); money.forceActiveFocus(); keyClick(Qt.Key_A, Qt.ControlModifier); type("9000"); keyClick(Qt.Key_Tab);
        verify(money.invalid); compare(money.value, 9000);
        compare(whole.text, "7"); whole.forceActiveFocus(); keyClick(Qt.Key_A, Qt.ControlModifier); type("1,500"); compare(whole.value, 1500);
        whole.value = 3; compare(whole.text, "3");
    }
    function test_vertical(): void {
        tall.forceActiveFocus(); const h = tall.height;
        type("a"); keyClick(Qt.Key_Return, Qt.ShiftModifier); type("b"); compare(tall.text, "a\nb"); tryVerify(() => tall.height > h + 8);
        for (let i = 0; i < 5; i++) keyClick(Qt.Key_Return, Qt.ShiftModifier);
        wait(500); const max = tall.height; keyClick(Qt.Key_Return, Qt.ShiftModifier); wait(300); compare(tall.height, max);
        keyClick(Qt.Key_Return); compare(spy.n, 1);
    }
    function test_disabledAndReadOnly(): void {
        mouseClick(off, 30, 12); verify(!off.activeFocus);
        mouseClick(locked, 30, 12); type("z"); compare(locked.text, "abc");
    }
    function test_limit(): void { first.characterLimit = 3; first.forceActiveFocus(); type("abcd"); compare(first.text, "abcd"); verify(first.invalid); keyClick(Qt.Key_Backspace); verify(!first.invalid); first.characterLimit = 0; }
    function test_secure(): void {
        secret.forceActiveFocus(); keyClick("a"); verify(!secret.capsLock); compare(secret.echoMode, TextInput.Password);
        keyClick(Qt.Key_B, Qt.NoModifier); keyClick("Q", Qt.NoModifier); wait(1);
        mouseClick(secret, secret.width - 14, 14); compare(secret.echoMode, TextInput.Normal);
        picture("secure-revealed");
        keyClick(Qt.Key_Tab); // To the eye
        verify(!secret.input.activeFocus); keyClick(Qt.Key_Space); compare(secret.echoMode, TextInput.Password);
        secret.forceActiveFocus(); back.forceActiveFocus(); verify(!secret.revealed);
    }
    function test_contextMenu(): void {
        first.text = "abc"; mouseClick(first, 40, 12, Qt.RightButton); verify(first.menuOpen); picture("menu");
        keyClick(Qt.Key_Up); keyClick(Qt.Key_Return); verify(!first.menuOpen || true); tryCompare(first, "menuOpen", false); compare(first.input.selectedText, "abc"); compare(spy.n, 0);
        mouseClick(first, 40, 12, Qt.RightButton); keyClick(Qt.Key_Escape); tryCompare(first, "menuOpen", false);
    }
    function test_combo(): void {
        combo.forceActiveFocus(); type("l"); compare(combo.text, "lviv"); compare(combo.input.selectedText, "viv");
        type("u"); compare(combo.text, "lutsk"); keyClick(Qt.Key_Return); compare(combo.text, "Lutsk");
        keyClick(Qt.Key_Down); verify(combo.isPresented); picture("combo");
        keyClick(Qt.Key_Down); keyClick(Qt.Key_Return); compare(combo.text, "Odesa"); compare(spy.last, "Odesa"); tryCompare(combo, "isPresented", false);
        keyClick(Qt.Key_A, Qt.ControlModifier); type("Rome"); keyClick(Qt.Key_Return); compare(combo.text, "Rome"); compare(combo.options.length, 4); compare(combo.selection, -1);
        mousePress(combo, combo.width - 14, 14); verify(combo.isPresented); mouseRelease(combo, combo.width - 14, 14); wait(350);
        mouseClick(combo, 40, 28 + 5 + 5 + 13); compare(combo.text, "Kyiv");
        keyClick(Qt.Key_Down); keyClick(Qt.Key_Escape); tryCompare(combo, "isPresented", false); compare(combo.text, "Kyiv");
    }
    function test_comboSearch(): void {
        combo.forceActiveFocus(); type("l"); verify(combo.isPresented);
        const list = popupOf(combo), shown = () => combo.isPresented ? list.items.map(r => r.title) : null;
        compare(shown(), ["Lviv", "Lutsk"]); picture("combo-search");
        type("u"); compare(shown(), ["Lutsk"]); keyClick(Qt.Key_Backspace); compare(combo.text, "lu"); compare(shown(), ["Lutsk"]); // Takes the completion away
        keyClick(Qt.Key_Backspace); keyClick(Qt.Key_Backspace); compare(combo.text, ""); compare(shown().length, 4);
        type("i"); compare(shown(), ["Kyiv", "Lviv"]); compare(combo.text, "i"); compare(list.current, -1); keyClick(Qt.Key_Down); keyClick(Qt.Key_Return); compare(combo.text, "Kyiv"); tryCompare(combo, "isPresented", false);
        const many = Array.from({ length: 40 }, (_, i) => "Font " + (100 + i));
        const before = combo.options; combo.options = many; compare([...combo.found("font")], many, "Equal ones keep their order"); combo.options = before;
        type("x"); compare(shown(), []); keyClick(Qt.Key_Return); compare(combo.text, "x"); tryCompare(combo, "isPresented", false); // An own value
        combo.ownValues = false; combo.text = ""; type("sk"); compare(list.current, 0); keyClick(Qt.Key_Return); compare(combo.text, "Lutsk"); combo.ownValues = true;
        combo.options = ["Noto Sans Mono", "Rubik", "Monospace"]; compare([...combo.found("mono noto")], ["Noto Sans Mono"], "Words in any order"); compare([...combo.found("rubk")], []);
        Theme.search = (options, typed) => typed === "rubk" ? ["Rubik"] : [...options].reverse(); compare([...combo.found("rubk")], ["Rubik"]); compare([...combo.found("mono")], ["Monospace", "Noto Sans Mono", "Rubik"], "Exact ones stay first");
        Theme.search = null; combo.options = before;
        keyClick(Qt.Key_Down); compare(shown().length, 4, "Opened by hand it has them all"); compare(list.current, 2); keyClick(Qt.Key_Escape);
    }
    function popupOf(field: Item): var { for (const o of field.resources) if (o.item?.handleKey) return o.item; for (const o of field.children) if (o.item?.handleKey) return o.item; return null; }
    function test_comboGrowsOutOfTheField(): void {
        combo.forceActiveFocus(); combo.open(); const list = popupOf(combo), drop = list.background; combo.close(); tryCompare(list, "visible", false, 1500); combo.open(); wait(30); // The test before may have left it on its way
        verify(drop.progress < 0.9, "It does not jump"); verify(drop.body.height < list.height); tryVerify(() => drop.progress === 1, 1500);
        fuzzyCompare(drop.body.height, list.height, 0.5); combo.close(); verify(!combo.isPresented); wait(60); verify(list.visible, "It is still on its way back"); combo.open(); tryVerify(() => drop.progress === 1, 1500); verify(list.visible);
        let left = -1; const seen = () => { if (!list.visible) left = drop.progress; }; list.visibleChanged.connect(seen);
        combo.close(); tryCompare(list, "visible", false, 1500); list.visibleChanged.disconnect(seen);
        verify(left >= 0 && left < 0.02, "Nothing of it is cut off: " + left); tryVerify(() => !drop.running, 500, "Its clock stops");
        Theme.reduceMotion = true; combo.open(); tryVerify(() => drop.progress === 1, 800); combo.close(); tryCompare(list, "visible", false, 800); Theme.reduceMotion = false;
    }
    function test_comboDragOut(): void {
        combo.text = "Kyiv"; combo.forceActiveFocus(); combo.open(); wait(350);
        mousePress(combo, 40, 80); mouseMove(combo, 40, 400); mouseRelease(combo, 40, 400); compare(combo.text, "Kyiv"); verify(combo.isPresented); combo.close();
    }
    function test_tokens(): void {
        tokens.forceActiveFocus(); type("Olena"); keyClick(Qt.Key_Return); type("Taras,"); compare(tokens.tokens, ["Olena", "Taras"]);
        type("taras,"); verify(tokens.invalid); compare(tokens.tokens.length, 2); keyClick(Qt.Key_A, Qt.ControlModifier); keyClick(Qt.Key_Delete);
        type("an"); verify(tokens.isPresented); picture("tokens"); keyClick(Qt.Key_Down); keyClick(Qt.Key_Return); compare(tokens.tokens[2], "Andrii");
        keyClick(Qt.Key_Backspace); compare(tokens.from, 2); compare(tokens.tokens.length, 3);
        keyClick(Qt.Key_Left, Qt.ShiftModifier); compare(tokens.from, 1); compare(tokens.to, 2); picture("tokens-selected");
        keyClick(Qt.Key_Backspace); compare(tokens.tokens, ["Olena"]);
        keyClick(Qt.Key_Left); keyClick(Qt.Key_Return); compare(tokens.tokens, []); compare(tokens.text, "Olena");
        back.forceActiveFocus(); compare(tokens.tokens, ["Olena"]); // Leaving makes a token
    }
    function test_tokenDrag(): void {
        tokens.tokens = ["AAAA", "BBBB", "CCCC"]; wait(400);
        const y = 14, step = tokens.spots[1].x;
        mousePress(tokens, 20, y); mouseMove(tokens, 40, y); mouseMove(tokens, 60, y); mouseMove(tokens, 20 + step * 2, y + 2);
        picture("token-drag");
        mouseRelease(tokens, 20 + step * 2, y + 2); compare(tokens.tokens, ["BBBB", "CCCC", "AAAA"]);
        mouseDoubleClickSequence(tokens, 20, y); compare(tokens.text, "BBBB");
    }
    function test_editor(): void {
        editor.forceActiveFocus(); type("cat"); keyClick(Qt.Key_Tab); type("Cat cat"); compare(editor.text, "cat\tCat cat");
        back.forceActiveFocus(); editor.input.cursorPosition = 0; editor.forceActiveFocus();
        keyClick(Qt.Key_F, Qt.ControlModifier); verify(editor.findPresented); tryVerify(() => editor.finder.queryField.input.activeFocus);
        type("cat"); compare(editor.matches.length, 3); compare(editor.match, 0);
        keyClick(Qt.Key_Return); compare(editor.match, 1); keyClick(Qt.Key_Return, Qt.ShiftModifier); keyClick(Qt.Key_Return, Qt.ShiftModifier); compare(editor.match, 2);
        editor.finder.replaceShown = true; picture("find");
        editor.matchCase = true; compare(editor.matches.length, 2); editor.matchCase = false;
        compare(editor.replaceAll("dog!"), 3); compare(editor.text, "dog!\tdog! dog!");
        keyClick(Qt.Key_Escape); verify(!editor.findPresented); verify(editor.input.activeFocus);
        keyClick(Qt.Key_Z, Qt.ControlModifier); compare(editor.text, "cat\tCat cat");
        keyClick(Qt.Key_Z, Qt.ControlModifier | Qt.ShiftModifier); compare(editor.text, "dog!\tdog! dog!");
        keyClick(Qt.Key_Backtab); verify(!editor.activeFocus);
    }
    function test_editorScroll(): void {
        editor.text = Array.from({ length: 40 }, (x, i) => "line " + i).join("\n"); editor.forceActiveFocus();
        editor.input.cursorPosition = editor.input.length; tryVerify(() => editor.input.parent.parent.contentY > 100); picture("editor-scroll");
        mouseWheel(editor, 50, 60, 0, 1200); compare(editor.input.parent.parent.contentY < 100, true);
    }
    function test_link(): void {
        mousePress(link); mouseMove(link, 200, 100); mouseRelease(link, 200, 100); compare(spy.last, "");
        mouseClick(link); compare(spy.last, "https://example.com"); spy.last = ""; back.forceActiveFocus();
        link.forceActiveFocus(Qt.TabFocusReason); verify(link.focusVisible); keyClick(Qt.Key_Return); compare(spy.last, "https://example.com");
    }
    function test_selectable(): void { mouseDoubleClickSequence(useful, 15, 8); compare(useful.selectedText, "Serial"); type("z"); compare(useful.text, "Serial 42-17 end"); }
    function test_more(): void { verify(more.overflows); const h = more.height; mouseClick(more, 8, more.height - 8); verify(more.isExpanded); tryVerify(() => more.height > h + 20); mouseClick(more, 8, more.height - 8); tryCompare(more, "height", h); }
}
