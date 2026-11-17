import QtQuick
import QtTest
import "../kit"

TestCase {
    id: tc
    name: "Wishes"; when: windowShown; width: 500; height: 500; visible: true
    property string log: ""
    TextInput { id: field; y: 470; width: 100; height: 20 }
    Column {
        spacing: 12
        SToggle { id: sw; toggleStyle: "switch" }
        SToggle { id: checkbox; text: "Box" }
        SToggle { id: press; toggleStyle: "button"; text: "Press" }
        SSlider { id: slider; width: 200 }
        SPicker { id: seg; pickerStyle: "segmented"; options: ["A", "B", "C"]; selection: "A"; width: 200 }
        SPicker { id: radio; pickerStyle: "radioGroup"; options: ["A", "B"]; selection: "A" }
    }
    ListView { id: list; x: 250; width: 200; height: 200; model: 50; clip: true; delegate: Item { width: 200; height: 30 } }
    SScrollBar { id: bar; flickable: list; mode: "legacy"; anchors { right: list.right; top: list.top; bottom: list.bottom } }
    SIcon { id: icon; y: 440; name: "search"; size: 20 }
    Item { anchors.fill: parent; SAlert { id: alert; title: "Delete?"; actions: [{ text: "Delete", isDefault: true, action: () => tc.log += "D" }, { text: "Cancel", role: "cancel", action: () => tc.log += "C" }] } }

    function press_(item, x) { mouseMove(item, x, item.height / 2); mouseClick(item, x, item.height / 2); }
    function test_focusStays() {
        for (const c of [sw, checkbox, press, slider, seg, radio]) c.focusOnPress = false;
        field.forceActiveFocus();
        press_(sw, sw.width - 10); verify(sw.isOn); verify(field.activeFocus, "switch");
        press_(checkbox, 6); verify(checkbox.isOn); verify(field.activeFocus, "checkbox");
        press_(press, 10); verify(press.isOn); verify(field.activeFocus, "button");
        press_(slider, 150); verify(slider.value > 0.5); verify(field.activeFocus, "slider");
        press_(seg, 170); compare(seg.selection, "C"); verify(field.activeFocus, "segmented");
        mouseClick(radio, 6, radio.height - 8); compare(radio.selection, "B"); verify(field.activeFocus, "radio");
        sw.focusOnPress = true; press_(sw, sw.width - 10); verify(sw.activeFocus);
    }
    Row { y: 400; SButton { id: del; icon: "delete" } SButton { id: calm; icon: "remove"; intent: "" } SButton { id: less; icon: "remove"; repeats: true } SButton { id: gear; icon: "settings" }
        SControlGroup { id: pair; items: [{ icon: "add" }, { icon: "remove" }, { icon: "edit", checked: false }] } }
    SToolbarItem { id: mk; icon: "create_new_folder" }
    SToolbarItem { id: door; icon: "add"; menu: [{ text: "A" }] }
    function parts(item) { return Array.from(item.children).reduce((all, c) => all.concat(c instanceof SControl ? [c] : [], parts(c)), []); }
    function test_intentFill() { // The numbers other programs have copied. Then they can drop the copy
        const was = [Theme.dark, Theme.increaseContrast];
        for (const dark of [true, false]) for (const contrast of [true, false]) {
            Theme.dark = dark; Theme.increaseContrast = contrast;
            compare(Theme.intentFill("destructive"), contrast ? Theme.destructive : Theme.mix(Theme.destructive, "#000000", 0.33)); compare(Theme.dangerFill, Theme.intentFill("destructive"));
            for (const intent of ["change", "create", "info"]) {
                let fill = Theme.intentTone(intent);
                for (let i = 0; i < 8 && Theme.onColor(fill).hslLightness > 0.5 && 1.05 / (Theme.luminance(fill) + 0.05) < 5; i++) fill = Theme.mix(fill, "#000000", 0.08);
                compare(Theme.intentFill(intent), fill, intent);
            }
        }
        [Theme.dark, Theme.increaseContrast] = was;
    }
    SMenuBar { id: menus; visible: false }
    function test_undo() { // Bringing a value back alters it. Undo in a text is no such action
        compare(Theme.intentOf("undo", ""), "change");
        const undo = menus.standard().reduce((all, m) => all.concat(m.groups), []).reduce((all, g) => all.concat(g[1]), []).find(i => i.icon === "undo"); verify(undo); compare(Theme.intentOfItem(undo), "");
    }
    function test_actionColors() {
        compare(del.pressColor, Theme.red); compare(calm.pressColor.a, 0); compare(less.pressColor.a, 0); compare(gear.pressColor.a, 0);
        compare(parts(pair).filter(p => p.item).map(p => p.intent), ["create", "destructive", ""]); compare(mk.intent, "create"); compare(door.intent, "");
        compare(Theme.intentOfItem({ icon: "delete", intent: "" }), ""); compare(Theme.intentOfItem({ text: "A", role: "destructive" }), "destructive"); compare(Theme.intentOfItem({ icon: "add", role: "cancel" }), "");
        checkbox.isOn = false; tryVerify(() => checkbox.pressColor.a > 0);
        Theme.actionColors = false;
        verify(!del.tells); verify(!parts(pair).some(p => p.tells)); verify(!checkbox.tells); compare(Theme.intentTone("create"), Theme.green);
        Theme.actionColors = true; verify(del.tells);
    }
    function test_scrollBar() {
        list.contentY = 0; tryVerify(() => bar.shown);
        const most = list.contentHeight - list.height, x = bar.width / 2;
        mouseMove(bar, x, 10); wait(20); // As a hand does, or the hover stays for ever
        mousePress(bar, x, 10); mouseMove(bar, x, 60); mouseMove(bar, x, 100); verify(list.contentY > most * 0.4, list.contentY);
        mouseMove(bar, x, 400); compare(Math.round(list.contentY), most); mouseRelease(bar, x, 400);
        compare(bar.used.phase, "idle");
        mouseMove(bar, x, 10); wait(20); mouseClick(bar, x, 10); tryVerify(() => Math.abs(list.contentY - (most - 180)) < 1); // A page up
        wait(400); compare(bar.used.phase, "idle");
        list.contentY = 0; verify(bar.place < 3); // The view leads as well
        mouseMove(tc, 480, 400); wait(50); mouseMove(tc, 300, 300); bar.mode = "overlay"; tryVerify(() => !bar.visible, 3000); mouseWheel(list, 50, 50, 0, -120); tryVerify(() => bar.shown); tryVerify(() => !bar.visible, 4000);
        bar.mode = "legacy";
    }
    function test_returnOnFocusedButton() {
        log = ""; alert.present(); wait(500); keyClick(Qt.Key_Return); compare(log, "D"); tryVerify(() => !alert.visible, 3000);
        log = ""; alert.present(); wait(500);
        for (let i = 0; i < 4 && tc.Window.activeFocusItem?.buttonRole !== "cancel"; i++) keyClick(Qt.Key_Tab);
        compare(tc.Window.activeFocusItem.buttonRole, "cancel"); keyClick(Qt.Key_Return); compare(log, "C"); tryVerify(() => !alert.visible, 3000);
    }
    function test_symbolsWithoutFont() {
        const usual = Theme.symbolFont; verify(usual !== ""); compare(icon.text, "search");
        const w = icon.width; Theme.symbolFont = "";
        compare(icon.text, "⌕"); compare(icon.width, 20); icon.name = "rocket_launch"; compare(icon.text, "▢"); icon.name = ""; compare(icon.text, "");
        Theme.symbolFont = usual; icon.name = "search"; compare(icon.text, "search"); compare(icon.width, w);
    }
}
