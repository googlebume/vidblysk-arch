import QtQuick
import QtTest
import "../kit"

TestCase {
    id: t
    name: "Navigation"; when: windowShown; width: 1000; height: 640; visible: true
    readonly property string shots: "/tmp/swiftui-preview/nav/"

    Rectangle { anchors.fill: parent; color: Theme.windowBg }
    Component { id: stackC
        SNavigationStack {
            width: 300; height: 300
            rootPage: SNavigationPage { title: "Root"; SNavigationLink { objectName: "link"; stack: parent.parent?.parent?.parent?.parent?.parent?.stack ?? null; value: "a"; text: "A" } }
            destination: SNavigationPage { title: String(value ?? "") }
        } }
    Component { id: splitC
        SNavigationSplitView {
            width: 900; height: 400
            sidebar: Rectangle { color: "transparent" }
            content: Rectangle { color: "gray" }
            detail: Rectangle { color: "teal" }
        } }
    Component { id: sidebarC
        SSidebar {
            property int hits: 0
            width: 220; height: 400; selection: "a"; searchable: true; onChosen: hits++
            sections: [{ title: "One", items: [{ value: "a", text: "Alpha", icon: "home" }, { value: "b", text: "Beta", icon: "star", badge: 3 }, { value: "x", text: "Off", enabled: false }] },
                { title: "Two", items: [{ value: "g", text: "Group", icon: "folder", items: [{ value: "g1", text: "Child", icon: "draft" }] }, { value: "z", text: "Zeta", icon: "map" }] }]
        } }
    Component { id: tabsC
        STabView {
            width: 500; height: 260
            STab { title: "One"; Rectangle { anchors.fill: parent; color: "teal" } }
            STab { title: "Two"; badge: "3"; Rectangle { anchors.fill: parent; color: "indianred" } }
            STab { title: "Off"; enabled: false }
            STab { title: "Four"; section: "More"; Rectangle { anchors.fill: parent; color: "goldenrod" } }
        } }
    Component { id: pagesC
        STabView {
            width: 300; height: 200; tabViewStyle: "page"
            STab { title: "1"; Rectangle { anchors.fill: parent; color: "teal" } }
            STab { title: "2"; Rectangle { anchors.fill: parent; color: "indianred" } }
            STab { title: "3"; Rectangle { anchors.fill: parent; color: "goldenrod" } }
        } }
    Component { id: barC
        SToolbar {
            id: bar
            property string log: ""
            width: 700; title: "Title"; customizable: true
            SToolbarItem { itemId: "back"; icon: "chevron_left"; text: "Back"; placement: "navigation"; customizationBehavior: "disabled"; onTriggered: bar.log += "back " }
            SToolbarItem { itemId: "bold"; icon: "format_bold"; text: "Bold"; onTriggered: bar.log += "bold " }
            SToolbarItem { itemId: "off"; icon: "block"; text: "Off"; enabled: false; onTriggered: bar.log += "off " }
            SToolbarItem { itemId: "low"; icon: "table"; text: "Low"; visibilityPriority: "low"; onTriggered: bar.log += "low " }
            SToolbarSpacer {}
            SToolbarItem { itemId: "pic"; icon: "image"; text: "Pic"; onTriggered: bar.log += "pic " }
            SToolbarItem { itemId: "print"; icon: "print"; text: "Print"; shownByDefault: false }
            SToolbarItem { itemId: "find"; text: "Find"; placement: "search"; searchMinimized: true }
            SToolbarItem { itemId: "done"; icon: "check"; text: "Done"; placement: "confirmationAction"; onTriggered: bar.log += "done " }
        } }
    Component { id: windowC; SWindowFrame { property int closes: 0; property int folds: 0; x: 20; y: 20; defaultWidth: 400; defaultHeight: 300; maximumWidth: 700; maximumHeight: 500; title: "Window"; onCloseRequested: closes++; onMinimizeRequested: folds++ } }
    Component { id: stripC; STabStrip { property int adds: 0; width: 430; onAddRequested: adds++; model: ListModel { ListElement { title: "A"; icon: ""; edited: false } ListElement { title: "B"; icon: ""; edited: true } ListElement { title: "C"; icon: ""; edited: false } } } }
    Component { id: inspectorC; SInspector { width: 600; height: 300; inspector: Item {} } }
    Component { id: dotsC; SPageControl { count: 5; onPicked: p => currentPage = p } }

    function init() { Theme.reduceMotion = false; Theme.slow = 1; }
    function make(c, p) { const s = createTemporaryObject(c, t, p ?? {}); waitForRendering(s); wait(120); return s; }
    function snap(item, name) { const image = grabImage(item); image.save(shots + "t_" + name + ".png"); }
    function drag(item, x1, y1, x2, y2, steps, release) {
        mousePress(item, x1, y1);
        for (let i = 1; i <= steps; i++) mouseMove(item, x1 + (x2 - x1) * i / steps, y1 + (y2 - y1) * i / steps, 12);
        if (release !== false) { wait(120); mouseRelease(item, x2, y2); }
    }

    function test_stackPushPop() {
        const s = make(stackC); compare(s.title, "Root"); verify(!s.canGoBack);
        s.push("a"); s.push("b"); compare(s.title, "b"); tryCompare(s, "moving", false); compare(s.cards.length, 3); compare(s.depth, 2);
        compare(s.history.map(h => h.text).join(), "a,Root");
        mouseClick(s, 26, 24); compare(s.path.length, 1); tryCompare(s, "moving", false); compare(s.cards.length, 2);
        keyClick(Qt.Key_BracketLeft, Qt.ControlModifier); compare(s.path.length, 0); keyClick(Qt.Key_BracketLeft, Qt.ControlModifier); compare(s.path.length, 0);
        s.path = ["x", "y", "z"]; tryCompare(s, "moving", false); compare(s.title, "z"); s.popToRoot(); tryCompare(s, "moving", false); compare(s.cards.length, 1);
    }
    function test_stackSwipe() {
        const s = make(stackC); s.path = ["a", "b"]; tryCompare(s, "moving", false);
        drag(s, 8, 150, 100, 150, 10, false); verify(s.depth < 1.85 && s.depth > 1.5, "follows the finger: " + s.depth); snap(s, "swipe");
        wait(150); mouseMove(s, 60, 150); wait(150); mouseRelease(s, 60, 150); compare(s.path.length, 2); tryCompare(s, "depth", 2); // Changed the mind
        drag(s, 8, 150, 230, 150, 10); compare(s.path.length, 1); tryCompare(s, "moving", false); compare(s.depth, 1);
        drag(s, 120, 150, 280, 150, 10); compare(s.path.length, 1); // Not from the edge
    }
    function test_stackLongPress() {
        const s = make(stackC); s.path = ["a", "b", "c"]; tryCompare(s, "moving", false);
        mousePress(s, 26, 24); wait(500); snap(t, "history"); mouseRelease(s, 26, 24); compare(s.path.length, 3);
        keyClick(Qt.Key_Down); keyClick(Qt.Key_Down); keyClick(Qt.Key_Return); tryVerify(() => s.path.length === 1); compare(s.title, "a");
    }
    function test_stackReduceMotion() { Theme.reduceMotion = true; const s = make(stackC); s.push("a"); compare(s.depth, 1); }

    function test_splitFoldAndLimits() {
        const s = make(splitC); compare(s.sidebarEnd, 208);
        drag(s, 208, 200, 260, 200, 5); compare(s.sidebarWidth, 252);
        drag(s, 260, 200, 700, 200, 5); compare(s.sidebarWidth, 300);
        mouseDoubleClickSequence(s, 308, 200); tryCompare(s, "sidebarWidth", 200); // Glides there
        drag(s, 208, 200, 40, 200, 6); compare(s.columnVisibility, "doubleColumn"); tryCompare(s, "sidebarEnd", 0);
        s.toggleSidebar(); compare(s.columnVisibility, "all"); tryCompare(s, "sidebarEnd", 208);
        s.forceActiveFocus(); keyClick(Qt.Key_S, Qt.ControlModifier | Qt.AltModifier); compare(s.sidebarShown, false); tryCompare(s, "sidebarEnd", 0);
        mouseClick(s, 28, 24); compare(s.sidebarShown, true); // The button rides after the window buttons
    }
    function test_splitTight() {
        const s = make(splitC); s.width = 560; verify(s.tight); verify(!s.sidebarShown); tryCompare(s, "sidebarEnd", 0);
        s.toggleSidebar(); verify(s.sidebarShown); compare(s.detailItem.parent.parent.x, 200); // Lies over, moves nothing
        tryCompare(s, "sidebarEnd", 208); snap(s, "tight");
        mouseClick(s, 500, 200); verify(!s.sidebarShown);
        s.width = 900; verify(s.sidebarShown);
    }
    function test_splitCompact() {
        const s = make(splitC); s.width = 360; verify(s.compact); compare(s.compactColumn, "sidebar");
        s.show("content"); s.show("detail"); wait(700);
        drag(s, 6, 200, 260, 200, 8); compare(s.compactColumn, "content"); wait(600);
        keyClick(Qt.Key_Escape); s.back(); compare(s.compactColumn, "sidebar");
    }

    function test_sidebar() {
        const s = make(sidebarC); s.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Down); compare(s.selection, "b"); keyClick(Qt.Key_Down); compare(s.selection, "g"); // Skips the disabled one
        keyClick(Qt.Key_Left); compare(s.rows.length, 5); keyClick(Qt.Key_Down); compare(s.selection, "z");
        keyClick(Qt.Key_Up); keyClick(Qt.Key_Right); keyClick(Qt.Key_Down); compare(s.selection, "g1"); keyClick(Qt.Key_Left); compare(s.selection, "g");
        keyClick(Qt.Key_Home); compare(s.selection, "a"); keyClick(Qt.Key_End); compare(s.selection, "z"); keyClick("b"); compare(s.selection, "b");
        wait(500); snap(s, "sidebar");
        s.searchText = "chi"; compare(s.rows.length, 2); wait(300); snap(s, "sidebar_search"); s.searchText = "qqq"; compare(s.rows.length, 0); s.searchText = "";
        const before = s.hits; wait(50); mouseClick(s, 80, 38 + 4 + 30 + 30 + 30 + 12); compare(s.hits, before); // Disabled
    }

    function test_tabBar() {
        const s = make(tabsC); compare(s.selection, "One"); wait(100); snap(s, "tabs");
        const bar = findBar(s); verify(bar);
        bar.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Right); compare(s.selection, "Two"); keyClick(Qt.Key_Right); compare(s.selection, "Four"); keyClick(Qt.Key_Home); compare(s.selection, "One");
        keyClick(Qt.Key_Tab, Qt.ControlModifier); compare(s.selection, "Two");
        mouseClick(bar, 20, 15); compare(s.selection, "One"); wait(600);
        drag(bar, 20, 15, bar.width - 20, 15, 8, false); snap(s, "tabs_drag"); compare(s.selection, "One"); mouseRelease(bar, bar.width - 20, 15); compare(s.selection, "Four");
        mousePress(bar, 20, 15); mouseMove(bar, 20, 200); mouseRelease(bar, 20, 200); compare(s.selection, "Four"); // Dragged out
        s.width = 220; wait(200); verify(bar.width <= 220); snap(s, "tabs_narrow");
    }
    function findBar(item) { for (const c of item.children) if (c instanceof STabBar) return c; return null; }
    function test_tabAdaptable() {
        const s = make(tabsC, { tabViewStyle: "sidebarAdaptable" }); verify(s.sided); s.width = 400; verify(!s.sided); s.width = 500; verify(s.sided);
        wait(600); snap(s, "adaptable"); s.adaptablePlacement = "tabBar"; wait(600); snap(s, "adaptable_bar");
    }
    function test_tabPages() {
        const s = make(pagesC); compare(s.selection, "1");
        drag(s, 250, 90, 120, 90, 8, false); compare(s.selection, "1"); snap(s, "pages"); wait(100); mouseRelease(s, 120, 90); compare(s.selection, s.selection);
        s.select("2"); wait(600); drag(s, 280, 90, 60, 90, 8); compare(s.selection, "3"); wait(600);
        drag(s, 280, 90, 100, 90, 8); compare(s.selection, "3"); s.forceActiveFocus(); keyClick(Qt.Key_Left); compare(s.selection, "2");
    }
    function test_pageControl() {
        const s = make(dotsC); mouseClick(s, s.width - 6, 12); compare(s.currentPage, 1); mouseClick(s, 10, 12); compare(s.currentPage, 0); mouseClick(s, 10, 12); compare(s.currentPage, 0);
        drag(s, 12, 12, 78, 12, 8); compare(s.currentPage, 4); s.forceActiveFocus(Qt.TabFocusReason); keyClick(Qt.Key_Left); compare(s.currentPage, 3);
        s.enabled = false; mouseClick(s, 10, 12); compare(s.currentPage, 3);
    }

    function at(bar, id) { return bar.plan.x[id] + 18; }
    function test_toolbarClicks() {
        const s = make(barC); for (const id of ["back", "bold", "off", "pic", "done"]) mouseClick(s, at(s, id), 26); compare(s.log, "back bold pic done ");
        mousePress(s, at(s, "bold"), 26); mouseMove(s, at(s, "bold"), 120); mouseRelease(s, at(s, "bold"), 120); compare(s.log, "back bold pic done ");
        compare(s.plan.groups.length, 5); // back | bold off low | pic | search | done
        mouseClick(s, at(s, "back"), 26); keyClick(Qt.Key_Right); keyClick(Qt.Key_Right); keyClick(Qt.Key_Space); compare(s.log, "back bold pic done back low "); // Skips the disabled one
    }
    function test_toolbarOverflow() {
        const s = make(barC); compare(s.overflow.length, 0);
        s.width = 380; wait(200); compare(s.overflow.map(i => i.itemId).join(), "low,pic"); verify(s.plan.x.back !== undefined && s.plan.x.done !== undefined); snap(s, "overflow");
        s.width = 250; wait(200); verify(s.overflow.length >= 3); verify(s.plan.x.done !== undefined);
        mouseClick(s, s.plan.moreX + 18, 26); wait(300); snap(t, "overflow_menu"); keyClick(Qt.Key_Down); keyClick(Qt.Key_Return); tryCompare(s, "log", "bold ");
    }
    function test_toolbarSearch() {
        const s = make(barC), x = at(s, "find"); mouseClick(s, x, 26); wait(500); verify(s.plan.x.find < x - 60); keyClick("a"); keyClick("b"); compare(s.items[7].searchText, "ab"); snap(s, "search");
        keyClick(Qt.Key_Escape); compare(s.items[7].searchText, ""); keyClick(Qt.Key_Escape); wait(500); compare(s.plan.x.find + 18, x);
    }
    function test_toolbarCustomize() {
        const s = make(barC); s.customizing = true; wait(700); snap(t, "customize");
        drag(s, at(s, "bold"), 26, at(s, "pic") + 14, 26, 10); verify(s.order.indexOf("bold") > s.order.indexOf("pic"), s.order.join()); wait(400);
        drag(s, at(s, "low"), 26, at(s, "low"), 200, 8); verify(!s.order.includes("low"), s.order.join()); wait(400);
        const kept = s.order.join(); drag(s, at(s, "back"), 26, 300, 26, 8); compare(s.order.join(), kept); // disabled: stays
        s.reset(); compare(s.current.join(), s.defaultOrder.join()); wait(400);
        s.dragStart(s.items[6], Qt.point(300, 150), true); s.dragMove(Qt.point(at(s, "pic") - 20, 26)); s.dragEnd(); verify(s.order.includes("print"));
        s.customizing = false; compare(s.log, "");
    }
    function test_toolbarLabels() { const s = make(barC, { toolbarLabelStyle: "titleAndIcon" }); verify(s.height > 60); snap(s, "labels"); s.toolbarLabelStyle = "titleOnly"; wait(500); snap(s, "titles"); compare(s.height, 52); }

    function test_windowButtonsAndResize() {
        const s = make(windowC); mouseMove(s, 20, 16); wait(200); snap(s, "window");
        mouseClick(s, 19, 16); compare(s.closes, 1); mouseClick(s, 42, 16); compare(s.folds, 1);
        mousePress(s, 19, 16); mouseMove(s, 100, 100); mouseRelease(s, 100, 100); compare(s.closes, 1);
        mouseClick(s, 65, 16); verify(s.zoomed); tryCompare(s, "width", 700); mouseClick(s, 65, 16); tryCompare(s, "width", 400);
        drag(s, 396, 296, 446, 326, 5); compare(s.width, 450); compare(s.height, 330); drag(s, 448, 200, 20, 200, 5); compare(s.width, 220);
        s.canClose = false; mouseClick(s, 19, 16); compare(s.closes, 1);
    }
    function test_strip() {
        const s = make(stripC); wait(300); snap(s, "strip"); mouseClick(s, 200, 16); compare(s.current, 1);
        drag(s, 60, 16, 330, 16, 12); compare(s.model.get(2).title, "A"); compare(s.current, 2); wait(500);
        const w = s.step; mouseMove(s, 60, 16); wait(200); mouseClick(s, 21, 16); compare(s.count, 2); compare(s.model.get(0).title, "C"); compare(s.step, w); compare(s.current, 1);
        mouseMove(s, 100, 300); mouseMove(t, 900, 600); tryVerify(() => s.step > w);
        keyClick(Qt.Key_W, Qt.ControlModifier); compare(s.count, 1); keyClick(Qt.Key_W, Qt.ControlModifier); compare(s.count, 1); // The last one stays
        mouseClick(s, s.width - 15, 16); compare(s.adds, 1);
    }
    function test_inspector() {
        const s = make(inspectorC); compare(s.taken, 190); drag(s, 410, 150, 350, 150, 5); compare(s.inspectorWidth, 250); drag(s, 350, 150, 100, 150, 5); compare(s.inspectorWidth, 300);
        drag(s, 300, 150, 580, 150, 6); verify(!s.isPresented); tryCompare(s, "taken", 0); s.width = 380; s.isPresented = true; compare(s.taken, 0); wait(600); mouseClick(s, 100, 20); verify(!s.isPresented);
    }
}
