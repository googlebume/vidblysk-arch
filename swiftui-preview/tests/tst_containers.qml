import QtQuick
import QtTest
import "../kit"

TestCase {
    id: t
    name: "Containers"; when: windowShown; width: 900; height: 600; visible: true
    readonly property string shots: "/tmp/swiftui-preview/nav/"
    Rectangle { anchors.fill: parent; color: Theme.windowBg }

    component Box: Rectangle { implicitWidth: 50; implicitHeight: 40; color: "teal" }
    Component { id: layoutC; SLayout { width: implicitWidth; height: implicitHeight; spacing: 10; Box { property int layoutPriority: 1 } Box { implicitWidth: 100; implicitHeight: 60 } Box { implicitWidth: 30 } } }
    Component { id: spacerC; SLayout { proposedWidth: 300; spacing: 0; Box {} SSpacer {} Box {} } }
    Component { id: gridC; SGrid { SGridRow { Box {} Box { implicitWidth: 100; implicitHeight: 80 } } Rectangle { implicitHeight: 2 } SGridRow { Box { implicitWidth: 60; property int gridCellColumns: 2; property bool flexible: true } } SGridRow { Box { implicitWidth: 20; property var gridCellAnchor: ({ x: 1, y: 0 }) } Box {} } } }
    Component { id: lazyC; SScrollView { id: view; width: 300; height: 200; property alias grid: grid; SLazyVGrid { id: grid; width: parent.width; scroll: view; model: 1000; cellLength: 40; columns: [{ adaptive: 60 }]; delegate: Rectangle { property int index } } } }
    Component { id: fitsC; SViewThatFits { width: 300; height: 40; Rectangle { implicitWidth: 250; implicitHeight: 20 } Rectangle { implicitWidth: 120; implicitHeight: 20 } SButton { text: "x" } } }
    Component { id: splitC
        SSplitView {
            width: 602; height: 200
            SSplitPane { minimum: 80; ideal: 150; maximum: 250; collapsible: true; Rectangle { anchors.fill: parent; color: "indianred" } }
            SSplitPane { minimum: 100; layoutPriority: 1; Rectangle { anchors.fill: parent; color: "teal" } }
            SSplitPane { minimum: 60; ideal: 120; Rectangle { anchors.fill: parent; color: "goldenrod" } }
        } }
    Component { id: concC; Rectangle { width: 200; height: 200; radius: 40; property alias inner: inner; SConcentric { id: inner; x: 10; y: 10; width: 180; height: 100; minimum: 4 } } }
    Component { id: ratioC; SAspectRatio { width: 200; height: 100 } }
    Component { id: insetC; SSafeAreaInset { width: 200; height: 100; bar: Rectangle { implicitHeight: 30; implicitWidth: 40 } Item { objectName: "in" } } }

    function init() { Theme.reduceMotion = false; Theme.slow = 1; }
    function make(c, p) { const s = createTemporaryObject(c, t, p ?? {}); waitForRendering(s); wait(100); return s; }
    function kids(s) { return s.children; }
    function drag(item, x1, y1, x2, y2) { mousePress(item, x1, y1); for (let i = 1; i <= 6; i++) mouseMove(item, x1 + (x2 - x1) * i / 6, y1 + (y2 - y1) * i / 6, 10); mouseRelease(item, x2, y2); }

    function test_hstack() {
        const s = make(layoutC), k = kids(s); compare(s.implicitWidth, 200); compare(s.implicitHeight, 60); compare(k[0].y, 10); compare(k[1].x, 60); compare(k[2].x, 170);
        s.alignment = "bottom"; tryCompare(k[0], "y", 20);
        s.proposedWidth = 130; tryVerify(() => s.implicitWidth === 130); tryCompare(k[0], "width", 50); // Priority 1 keeps its size
    }
    function test_changeIsAnimatedAndInterruptible() {
        const s = make(layoutC), k = kids(s); s.layout = "vstack"; wait(60); verify(s.mover.moving); const y = k[2].y; verify(y > 10 && y < 120, "on the way: " + y);
        s.layout = "hstack"; tryCompare(s.mover, "moving", false); compare(k[2].x, 170); compare(k[2].y, 10);
        Theme.reduceMotion = true; s.layout = "vstack"; wait(20); verify(!s.mover.moving); compare(k[2].y, 120);
    }
    function test_spacer() { const s = make(spacerC); compare(s.implicitWidth, 300); compare(kids(s)[2].x, 250); s.proposedWidth = 60; tryVerify(() => s.implicitWidth >= 60 && s.implicitWidth <= 110); }
    function test_custom() {
        const s = make(layoutC, { placeSubviews: (list, room) => ({ width: 90, height: 90, places: list.map((v, i) => ({ x: i * 20, y: i * 20 })) }) }); compare(s.implicitWidth, 90); compare(kids(s)[2].x, 40);
    }
    function test_flow() { const s = make(layoutC, { layout: "flow", alignment: "leading", proposedWidth: 165 }); compare(s.implicitWidth, 160); compare(s.implicitHeight, 60 + 10 + 40); compare(kids(s)[2].x, 0); compare(kids(s)[2].y, 70); }
    function test_empty() { const s = make(layoutC); for (const c of Array.from(kids(s))) c.visible = false; tryCompare(s, "implicitWidth", 0); }
    function test_grid() {
        const s = make(gridC); compare(s.plan.columns.join(), "50,100"); compare(s.implicitWidth, 158); const rows = s.children;
        compare(rows[0].children[0].y, 20); compare(rows[1].width, 158); compare(rows[2].children[0].width, 158); compare(rows[3].children[0].x, 30); compare(rows[3].children[0].y, 0);
        s.alignment = "topLeading"; tryCompare(rows[0].children[0], "y", 0);
    }
    function test_lazyGrid() {
        const s = make(lazyC); compare(s.grid.perLine, 4); compare(s.grid.implicitHeight, 250 * 48 - 8); verify(s.grid.lastMade < 60);
        s.scrollToPoint(0, 4000, false); verify(s.grid.firstMade > 250 && s.grid.lastMade - s.grid.firstMade < 60);
        s.width = 140; compare(s.grid.perLine, 2); s.grid.columns = [{ fixed: 40 }, { flexible: 10 }, { flexible: 10, maximum: 30 }]; compare(s.grid.tracks.length, 3); compare(s.grid.tracks[2].size, 30);
    }
    function test_viewThatFits() { const s = make(fitsC); compare(s.current, 0); s.width = 200; compare(s.current, 1); compare(s.options[0].opacity, 0); s.width = 20; compare(s.current, 2); compare(s.options[2].opacity, 1); s.width = 300; compare(s.current, 0); compare(s.options[2].opacity, 0); }
    function test_split() {
        const s = make(splitC); compare(s.sizes.join(), "150,330,120");
        drag(s, 150, 100, 200, 100); compare(s.sizes.join(), "200,280,120"); drag(s, 200, 100, 500, 100); compare(s.sizes[0], 250);
        drag(s, 250, 100, 100, 100); compare(s.sizes[0], 100);
        drag(s, 100, 100, 10, 100); verify(s.panes[0].collapsed); compare(s.sizes[0], 0); wait(900);
        drag(s, 2, 100, 120, 100); verify(!s.panes[0].collapsed); wait(900);
        mouseDoubleClickSequence(s, s.sizes[0], 100); verify(s.panes[0].collapsed); wait(300); grabImage(s).save(shots + "t_split.png"); wait(600);
        mouseDoubleClickSequence(s, 1, 100); verify(!s.panes[0].collapsed);
    }
    function test_splitPushesAndResizes() {
        const s = make(splitC); drag(s, 481, 100, 100, 100); compare(s.sizes[1], 100); verify(s.sizes[2] > 300); compare(s.sizes.reduce((a, b) => a + b, 0), 600); compare(s.sizes[0], 80); // Pushed the first one to its limit
        s.width = 802; compare(s.sizes[1], 300); s.width = 200; compare(Math.round(s.sizes.reduce((a, b) => a + b, 0)), 198);
    }
    function test_splitKeyboard() {
        const s = make(splitC); let divider = null; for (const c of s.children) if (c.activeFocusOnTab && c.fold !== undefined) { divider = c; break; }
        divider.forceActiveFocus(); keyClick(Qt.Key_Right); compare(s.sizes[0], 160); keyClick(Qt.Key_Left, Qt.ShiftModifier); compare(s.sizes[0], 110); keyClick(Qt.Key_Home); compare(s.sizes[0], 80); keyClick(Qt.Key_End); compare(s.sizes[0], 250);
        keyClick(Qt.Key_Return); verify(s.panes[0].collapsed); keyClick(Qt.Key_Return); compare(s.sizes[0], 250);
    }
    function test_concentric() { const s = make(concC); compare(s.inner.topLeftRadius, 30); compare(s.inner.bottomLeftRadius, 4); s.inner.height = 180; compare(s.inner.bottomRightRadius, 30); s.radius = 4; compare(s.inner.topLeftRadius, 4); }
    function test_ratio() { const s = make(ratioC); compare(s.box.width, 100); s.contentMode = "fill"; tryCompare(s.box, "width", 200); tryCompare(s.box, "height", 200); }
    function test_inset() { const s = make(insetC); compare(s.lost, 30); s.ignoresSafeArea = true; compare(s.lost, 0); compare(s.inset, 30); s.shown = false; tryCompare(s, "taken", 0); }
}
