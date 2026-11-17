import QtQuick
import QtTest
import "../kit"
import "../pages"

Item {
    id: stage
    width: 1000; height: 900
    AccessPage { id: page; anchors.fill: parent }
    Item {
        id: extra
        z: 1
        y: 700; width: parent.width; height: 200
        Rectangle { anchors.fill: parent; color: Theme.windowBg }
        SButton { id: before; x: 10; y: 10; text: "before" }
        SAccessFocusSection {
            id: section
            x: 120; y: 10; defaultItem: d
            Grid { columns: 2; spacing: 8; SButton { id: a; text: "a" } SButton { id: b; text: "b" } SButton { id: c; text: "c" } SButton { id: d; text: "d" } }
        }
        SButton { id: after; x: 300; y: 10; text: "after" }
        SAccessRating { id: rating; x: 400; y: 10 }
        SAccessRating { id: off; x: 400; y: 60; enabled: false }
        SAccessField { id: field; x: 600; y: 10 }
        SColorTabs { id: tabs; x: 600; y: 60; options: ["one", "two", "three"]; onPicked: i => currentIndex = i }
        SAccessContrast { id: pair; x: 10; y: 120; ink: "#767676"; surface: "#ffffff"; caption: "pair" }
    }
    SignalSpy { id: submitted; target: field; signalName: "submitted" }

    TestCase {
        name: "Access"; when: windowShown
        function find(root, test) { for (const c of root.children) { if (test(c)) return c; const f = find(c, test); if (f) return f; } return null; }
        function cleanupTestCase() { Theme.dark = true; Theme.increaseContrast = false; }

        function test_sectionTabAndArrows() {
            section.last = null;
            before.forceActiveFocus(Qt.TabFocusReason);
            keyClick(Qt.Key_Tab); tryVerify(() => d.activeFocus); verify(d.focusVisible); // The default one, not the first
            keyClick(Qt.Key_Up); verify(b.activeFocus);
            keyClick(Qt.Key_Left); verify(a.activeFocus);
            keyClick(Qt.Key_Tab); verify(after.activeFocus);
            keyClick(Qt.Key_Backtab); tryVerify(() => a.activeFocus); // Remembers
            keyClick(Qt.Key_Backtab); verify(before.activeFocus);
        }
        function test_sectionMouse() { section.last = null; before.forceActiveFocus(); mouseClick(c); wait(20); verify(c.activeFocus); }
        function test_sectionReset() { section.last = a; section.resetFocus(); wait(20); verify(d.activeFocus); }

        function test_ratingMouse() {
            rating.value = 3;
            mousePress(rating, rating.star * 4.5, 10); compare(rating.shown, 5); compare(rating.value, 3);
            mouseMove(rating, rating.star * 1.5, 10); compare(rating.shown, 2);
            mouseMove(rating, 10, 120); mouseRelease(rating, 10, 120); compare(rating.value, 3);
            mouseClick(rating, rating.star * 3.5, 10); compare(rating.value, 4);
            mouseClick(rating, rating.star * 3.5, 10); compare(rating.value, 3);
            mouseClick(off, 10, 10); compare(off.value, 3);
        }
        function test_ratingKeyboard() {
            rating.value = 4;
            rating.forceActiveFocus(Qt.TabFocusReason);
            keyClick(Qt.Key_Right); keyClick(Qt.Key_Right); compare(rating.value, 5);
            keyClick(Qt.Key_Home); compare(rating.value, 0); keyClick(Qt.Key_Left); compare(rating.value, 0);
            keyClick("2"); compare(rating.value, 2);
        }
        function test_ratingAccessible() {
            rating.value = 2;
            compare(rating.Accessible.role, Accessible.Slider);
            rating.Accessible.increaseAction(); compare(rating.value, 3);
            rating.Accessible.decreaseAction(); compare(rating.value, 2);
        }
        function test_field() {
            field.input.forceActiveFocus(Qt.TabFocusReason); keyClick("a"); compare(field.text, "a");
            submitted.clear(); keyClick(Qt.Key_Return); compare(submitted.count, 1);
        }
        function test_tabs() {
            tabs.currentIndex = 0;
            mouseClick(tabs, tabs.width - 5, 10); compare(tabs.currentIndex, 2);
            keyClick(Qt.Key_Left); compare(tabs.currentIndex, 1);
            mousePress(tabs, 5, 10); mouseMove(tabs, 5, 90); mouseRelease(tabs, 5, 90); compare(tabs.currentIndex, 1);
        }
        function test_contrast() { fuzzyCompare(pair.ratio, 4.54, 0.01); verify(pair.passes); pair.ink = "#80000000"; fuzzyCompare(pair.ratio, 4.00, 0.02); verify(!pair.passes); }

        function test_pageKeys() {
            const pad = find(page, i => i.label === "Поле для клавіш");
            pad.forceActiveFocus();
            keyPress(Qt.Key_Shift, Qt.ShiftModifier); compare(pad.mods, Qt.ShiftModifier); keyRelease(Qt.Key_Shift); compare(pad.mods, 0);
            keyPress(Qt.Key_K, Qt.ControlModifier); compare(pad.key, "K"); compare(pad.phase, ".down"); compare(pad.mods, Qt.ControlModifier);
            keyRelease(Qt.Key_K, Qt.ControlModifier); compare(pad.phase, ".up");
            keyClick(Qt.Key_Tab); verify(!pad.activeFocus);
        }
        function test_pageShortcuts() { keyClick(Qt.Key_S, Qt.ControlModifier); compare(page.shortcut, "Зберегти"); keyClick(Qt.Key_F2); compare(page.shortcut, "Перейменувати"); }
        function test_pageOrder() {
            page.ownOrder = true;
            const n = t => find(page, i => i.label === t);
            n("Перша").forceActiveFocus(Qt.TabFocusReason);
            for (const next of ["Третя", "Друга", "Четверта"]) { keyClick(Qt.Key_Tab); compare(page.focusedName, next); }
            keyClick(Qt.Key_Backtab); compare(page.focusedName, "Друга");
            page.ownOrder = false;
        }
        function test_pageAnnounces() { page.say("Готово", true); compare(page.said, "Одразу: Готово"); }
        function shoot(name) { let done = false; page.grabToImage(r => { r.saveToFile("/tmp/swiftui-preview/date/" + name + ".png"); done = true; }); tryVerify(() => done); }
        function test_typeStacks() {
            extra.visible = false;
            for (const s of [1.5, 3]) { page.typeScale = s; page.contentY = 1750; wait(200); shoot("t-type-" + s); }
            page.typeScale = 1; page.contentY = 0;
            find(page, i => i.label === "Кругла").forceActiveFocus(Qt.TabFocusReason); wait(400); shoot("t-focus-ring");
            find(page, i => i.label === "Власний ефект").forceActiveFocus(Qt.TabFocusReason); wait(400); verify(page.focused.focusVisible); shoot("t-focus-own");
            extra.visible = true;
        }
        function test_tokens() { // Prints what is below the minimum in the four appearances
            for (const contrast of [false, true]) for (const dark of [false, true]) {
                Theme.dark = dark; Theme.increaseContrast = contrast; wait(250);
                const low = [], look = i => { for (const c of i.children) { if (c.passes === false && c.parent && c.caption !== "AAA" && c !== pair) low.push(`${c.parent.modelData?.[0] ?? "-"}/${c.caption} ${c.ratio.toFixed(2)}<${c.required}`); look(c); } };
                look(page);
                console.log("LOW", dark ? "dark" : "light", contrast ? "contrast" : "", low.join("; "));
            }
        }
    }
}
