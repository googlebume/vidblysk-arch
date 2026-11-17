import QtQuick
import "../kit"

/** The scene of cursors.py: objectName is "what expected [x y]", x and y are parts of the size, the middle without them */
Window {
    width: 900; height: 760; visible: true
    Component.onCompleted: { Theme.backdrop = scene; Theme.reduceMotion = true; }
    Item { id: scene; anchors.fill: parent; Rectangle { anchors.fill: parent; color: Theme.windowBg } }
    Flow {
        id: all
        width: 560; spacing: 10; padding: 10
        SButton { objectName: "button hand"; text: "Button" }
        SButton { objectName: "buttonGlass hand"; text: "Glass"; buttonStyle: "glass" }
        SButton { objectName: "buttonOff forbidden"; text: "Off"; enabled: false }
        SButton { objectName: "buttonWorking arrow"; text: "Working"; working: true }
        Row { enabled: false; SButton { objectName: "insideDisabled forbidden"; text: "Group" } }
        Item { objectName: "rowOff forbidden"; width: 60; height: 24; enabled: false; SForbiddenArea {} MouseArea { anchors.fill: parent } }
        SToggle { objectName: "checkbox hand 0.1 0.5"; text: "Check" }
        SToggle { objectName: "switch hand"; toggleStyle: "switch" }
        SToggle { objectName: "switchOff forbidden"; toggleStyle: "switch"; enabled: false }
        SToggle { objectName: "toggleButton hand"; toggleStyle: "button"; text: "B" }
        SSlider { objectName: "slider hand"; width: 100 }
        SPicker { objectName: "segmented hand 0.8 0.5"; pickerStyle: "segmented"; options: ["A", { text: "B", enabled: false }, "C"]; selection: "A"; width: 160 }
        SPicker { objectName: "segmentOff forbidden"; pickerStyle: "segmented"; options: ["A", { text: "B", enabled: false }, "C"]; selection: "A"; width: 160 }
        SPicker { objectName: "popup hand"; options: ["A", "B"]; selection: "A" }
        SStepper { objectName: "stepper hand 0.9 0.25"; text: "" }
        STextField { objectName: "field beam"; width: 120 }
        STextField { objectName: "fieldEdge beam 0.02 0.5"; width: 120; icon: "search" }
        STextField { objectName: "fieldOff forbidden"; width: 120; enabled: false }
        SSearchField { objectName: "search beam"; width: 140 }
        SSecureField { objectName: "secure beam 0.3 0.5"; width: 120 }
        STextEditor { objectName: "editor beam 0.3 0.3"; width: 140; height: 60 }
        STabStrip { objectName: "tabs hand 0.2 0.5"; width: 220; model: ListModel { ListElement { title: "One"; icon: "draft"; edited: false } ListElement { title: "Two"; icon: "draft"; edited: false } } }
        SControlGroup { objectName: "group hand 0.2 0.5"; items: [{ icon: "add" }, { icon: "remove" }] }
        SSidebar { objectName: "sidebar hand 0.5 0.5"; width: 160; height: 60; sections: [{ items: [{ value: "a", text: "A" }, { value: "b", text: "B" }] }] }
        SList { objectName: "list hand 0.5 0.15"; width: 160; height: 100; listStyle: "plain"; rows: [{ id: "a", title: "A" }, { id: "b", title: "B", disabled: true }] }
        SList { objectName: "listOff forbidden 0.5 0.36"; width: 160; height: 100; listStyle: "plain"; rows: [{ id: "a", title: "A" }, { id: "b", title: "B", disabled: true }] }
        SList { objectName: "listEmpty arrow 0.5 0.9"; width: 160; height: 100; listStyle: "plain"; rows: [{ id: "a", title: "A" }] }
        STable { objectName: "tableHeader hand 0.2 0.1"; width: 240; height: 90; columns: [{ id: "n", title: "N", width: 100 }, { id: "m", title: "M", width: 100 }]; rows: [{ id: "a", n: "1", m: "2" }] }
        STextField { objectName: "clearButton hand 0.93 0.5"; width: 120; text: "abc"; clearButton: true }
        SContextMenu { objectName: "inContextMenu hand"; width: 80; height: 28; items: [{ text: "A" }]; SButton { text: "Right"; width: 80 } }
        STextField { objectName: "fieldFull beam"; width: 120; text: "Some text" }
        SDateField { objectName: "date beam 0.3 0.5" }
        SText { objectName: "text arrow"; text: "Plain" }
    }
    SMenu { id: menu; items: [{ text: "First item" }, { text: "Second item", enabled: false }] }
    STextField { id: under; objectName: "menuAnchor beam"; x: 620; y: 20; width: 200 }
    STextField { x: 620; y: 90; width: 200; height: 30 }
    SAlert { id: alert; title: "Question?" }
    function openMenu() { menu.openAt(under, 0, 40); }
    function closeMenu() { menu.close(); }
    function openAlert() { alert.present(); }
    function toggleOff() { for (const c of all.children) if (c.objectName.startsWith("button ")) c.enabled = !c.enabled; }
}
