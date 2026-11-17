import QtQuick
import QtTest
import "../kit"

TestCase {
    id: test
    name: "Forms"; when: windowShown; width: 900; height: 800; visible: true
    readonly property string shots: "/tmp/swiftui-preview/text/"
    Rectangle { id: back; anchors.fill: parent; color: Theme.windowBg }
    QtObject { id: spy; property int n: 0; property string last }
    SSearchField {
        id: search; x: 20; y: 20; width: 300; findShortcut: true
        scopes: ["All", "Work", "Home"]
        suggestions: text === "" ? [] : [{ title: "Anna", icon: "person", section: "People", token: { title: "Anna" } }, { title: "apple pie", section: "Topics", completion: "apple pie" }].filter(s => s.title.toLowerCase().startsWith(text.toLowerCase()))
        onSubmitted: t => { spy.n++; spy.last = t; }
        onDismissed: spy.last = "dismissed"
    }
    SForm {
        id: form; x: 400; y: 20; width: 460
        onSubmitted: spy.n++
        SSection {
            SLabeledContent { title: "Name"; STextField { id: name; title: "Name"; isRequired: true } }
            SLabeledContent { title: "A longer label"; STextField { id: mail; title: "Mail"; isRequired: true; validator: t => t.includes("@") ? "" : "no @" } }
            SLabeledContent { title: "Area"; STextField { id: area; title: "Area"; axis: "vertical" } }
        }
        SFormActions { id: actions; form: form }
    }
    SForm {
        id: grouped; x: 400; y: 320; width: 460; formStyle: "grouped"
        SSection { id: section; header: "Look"; isCollapsible: true; footer: "Footer"; SLabeledContent { title: "Size"; STextField { id: inside; title: "Size"; width: 90 } } SLabeledContent { title: "Version"; value: "1.0" } }
    }
    function type(s: string): void { for (const c of s) keyClick(c); }
    function picture(name: string): void { wait(450); const i = grabImage(test); try { i.save(shots + name + ".png"); } catch (e) {} } // The folder is temporary: without it only the picture is lost
    function init(): void {
        spy.n = 0; spy.last = ""; name.text = ""; mail.text = ""; area.text = ""; name.touched = false; mail.touched = false; name.dirty = false; mail.dirty = false; form.working = false;
        search.clear(); search.recents = []; search.scope = 0; section.isExpanded = true; back.forceActiveFocus();
    }
    function test_missing(): void {
        compare(form.missing, ["Name", "Mail"]); verify(!form.isValid); verify(!actions.button.enabled);
        mouseClick(actions.button); compare(spy.n, 0); verify(!name.invalid);
        mouseClick(actions, 40, actions.height / 2); verify(name.input.activeFocus); verify(name.invalid && mail.invalid);
        picture("form-missing");
    }
    function test_fill(): void {
        name.forceActiveFocus(); type("Olena"); keyClick(Qt.Key_Tab); verify(mail.input.activeFocus); type("a"); compare(form.missing, ["Mail"]);
        keyClick(Qt.Key_Return); compare(spy.n, 0); verify(mail.invalid); // Enter tells what is wrong
        keyClick(Qt.Key_End); type("@b"); verify(form.isValid); keyClick(Qt.Key_Return); compare(spy.n, 1);
        area.forceActiveFocus(); keyClick(Qt.Key_Return); compare(spy.n, 2);
        verify(actions.button.enabled); mouseClick(actions.button); compare(spy.n, 3);
        form.working = true; mouseClick(actions.button); name.forceActiveFocus(); keyClick(Qt.Key_Return); compare(spy.n, 3);
    }
    function test_columns(): void { // Labels end where the fields begin
        const a = name.mapToItem(form, 0, 0).x; compare(mail.mapToItem(form, 0, 0).x, a); compare(a, form.labelColumn + 10);
    }
    function test_collapse(): void {
        const h = section.height;
        mouseClick(section, 40, 10); verify(!section.isExpanded); tryVerify(() => section.height < h - 50);
        inside.forceActiveFocus(); verify(!inside.input.activeFocus); // Closed: out of reach
        section.children[0].forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Right); verify(section.isExpanded); keyClick(Qt.Key_Left); verify(!section.isExpanded); keyClick(Qt.Key_Space); verify(section.isExpanded); tryCompare(section, "height", h);
        picture("grouped");
    }
    function test_searchShortcut(): void { keyClick(Qt.Key_F, Qt.ControlModifier); verify(search.input.activeFocus); verify(search.isSearching); }
    function test_searchSuggestions(): void {
        search.forceActiveFocus(); type("a"); verify(search.isPresented); picture("search");
        verify(search.scopesShown);
        keyClick(Qt.Key_Down); keyClick(Qt.Key_Return); compare(search.tokens.length, 1); compare(search.text, "");
        type("ap"); keyClick(Qt.Key_Down); keyClick(Qt.Key_Return); compare(search.text, "apple pie"); compare(spy.last, "apple pie"); compare(search.recents, ["apple pie"]);
        picture("search-token");
        keyClick(Qt.Key_Home); keyClick(Qt.Key_Backspace); compare(search.selectedToken, 0); keyClick(Qt.Key_Backspace); compare(search.tokens.length, 0); compare(search.text, "apple pie");
    }
    function test_searchEscape(): void {
        search.forceActiveFocus(); type("zz"); keyClick(Qt.Key_Escape); compare(search.text, ""); verify(search.input.activeFocus);
        keyClick(Qt.Key_Escape); verify(!search.input.activeFocus); compare(spy.last, "dismissed"); verify(!search.isSearching);
    }
    function test_searchRecents(): void {
        search.recents = ["one", "two"]; search.forceActiveFocus(); keyClick(Qt.Key_Down); verify(search.isPresented); picture("recents");
        keyClick(Qt.Key_Down); keyClick(Qt.Key_Down); keyClick(Qt.Key_Return); compare(search.text, "two"); compare(search.recents, ["two", "one"]);
    }
    function test_scopes(): void {
        search.forceActiveFocus(); type("q"); wait(500);
        keyClick(Qt.Key_Tab); keyClick(Qt.Key_Right); compare(search.scope, 1); keyClick(Qt.Key_Left); keyClick(Qt.Key_Left); compare(search.scope, 0);
        mouseClick(search, 70, search.height - 10); compare(search.scope, 1);
    }
    function test_clearButton(): void { search.text = "abc"; mouseClick(search, search.width - 14, 14); compare(search.text, ""); verify(search.input.activeFocus); }
}
