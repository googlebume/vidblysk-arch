import QtQuick
import QtTest
import "../kit"

TestCase {
    id: t
    name: "Scrolling"; when: windowShown; width: 700; height: 500; visible: true

    Component {
        id: plain
        SScrollView {
            property int hits: 0
            property int refreshes: 0
            property alias column: column
            width: 200; height: 200
            onRefreshRequested: refreshes++
            Column {
                id: column
                width: parent.width
                Repeater { model: 20; Item { required property int index; width: parent.width; height: 50; MouseArea { anchors.fill: parent; onClicked: hits++ } } }
            }
        }
    }
    Component {
        id: nested
        SScrollView {
            property alias inner: inner
            width: 200; height: 200
            Column {
                width: parent.width
                SScrollView { id: inner; width: 200; height: 100; Rectangle { width: 10; height: 160 } }
                Rectangle { width: 10; height: 600 }
            }
        }
    }
    Component { id: strip; SScrollView { axes: "horizontal"; width: 200; height: 60; property alias row: row; scrollTargetLayout: row; Row { id: row; spacing: 10; Repeater { model: 10; Rectangle { width: 80; height: 60 } } } } }
    Component { id: sheet; SScrollView { axes: "both"; width: 200; height: 200; maximumZoom: 4; Rectangle { width: 200; height: 200 } } }

    Component { id: onPage; SPage { width: 500; height: 400; property alias inner: inner; title: "T"
        SExample { title: "E"; SScrollView { id: inner; width: 200; height: 150; dragWithMouse: true; Column { width: parent.width; Repeater { model: 10; Rectangle { width: 100; height: 50 } } } } } Item { width: 10; height: 900 } } }
    Component { id: edged; SScrollView { width: 200; height: 200; topBar: Item { implicitHeight: 40 } Column { width: parent.width; SScrollSection { id: one; objectName: "one"; scroll: parent.parent?.parent?.parent ?? null; title: "A"; Item { width: 10; height: 300 } } Item { width: 10; height: 400 } } } }

    function init() { Theme.reduceMotion = false; Theme.slow = 1; }
    function make(c, p) { const s = createTemporaryObject(c, t, p ?? {}); waitForRendering(s); return s; }
    function rest(s) { tryCompare(s, "scrollPhase", "idle", 4000); }

    function test_size() { const s = make(plain); compare(s.vertical.maximum, 800); compare(s.contentOffsetY, 0); }
    function test_wheel() {
        const s = make(plain);
        mouseWheel(s, 50, 50, 0, -120); compare(s.scrollPhase, "interacting"); rest(s); compare(s.contentOffsetY, 56);
        mouseWheel(s, 50, 50, 0, 1200); rest(s); compare(s.contentOffsetY, 0);
    }
    function event(pixels, angle, phase) { return { pixelDelta: Qt.point(0, pixels), angleDelta: Qt.point(0, angle), phase, modifiers: 0, x: 0, y: 0 }; }
    function test_scaledNotch() { // Wayland: a wheel has pixels, too, and the compositor scales its notch
        const s = make(plain);
        s.wheel(event(-25, -200, Qt.NoScrollPhase)); compare(s.contentOffsetY, 0); verify(s.vertical.springing); // No jump
        rest(s); fuzzyCompare(s.contentOffsetY, 200 / 120 * 56, 0.01);
        s.scrollToEdge("top"); rest(s);
        for (let i = 0; i < 8; i++) s.wheel(event(-2, -15, Qt.NoScrollPhase)); // A wheel with fine steps
        rest(s); fuzzyCompare(s.contentOffsetY, 56, 0.01);
    }
    function test_fineNotchOneTarget() {
        const s = make(strip, { scrollTargetBehavior: "viewAligned" });
        for (let i = 0; i < 8; i++) s.wheel(event(-2, -15, Qt.NoScrollPhase));
        rest(s); compare(s.contentOffsetX, 90);
    }
    function test_fingers() {
        const s = make(plain);
        s.wheel(event(0, 0, Qt.ScrollBegin));
        for (let i = 0; i < 5; i++) { s.wheel(event(-10, -80, Qt.ScrollUpdate)); compare(s.contentOffsetY, 10 * (i + 1)); wait(8); }
        s.wheel(event(0, 0, Qt.ScrollEnd)); compare(s.scrollPhase, "decelerating"); rest(s); verify(s.contentOffsetY > 60);
        const at = s.contentOffsetY;
        s.wheel(event(0, 0, Qt.ScrollBegin)); s.wheel(event(-10, -80, Qt.ScrollUpdate)); wait(8); s.wheel(event(-10, -80, Qt.ScrollUpdate));
        wait(200); compare(s.scrollPhase, "interacting"); // They lie still
        s.wheel(event(0, 0, Qt.ScrollEnd)); compare(s.scrollPhase, "idle"); compare(s.contentOffsetY, at + 20);
    }
    function test_keys() {
        const s = make(plain); s.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Down); rest(s); compare(s.contentOffsetY, 40);
        keyClick(Qt.Key_Space); rest(s); compare(s.contentOffsetY, 40 + 168);
        keyClick(Qt.Key_Space, Qt.ShiftModifier); rest(s); compare(s.contentOffsetY, 40);
        keyClick(Qt.Key_PageDown); keyClick(Qt.Key_PageDown); rest(s); compare(s.contentOffsetY, 40 + 336); // Quick presses add up
        keyClick(Qt.Key_End); rest(s); compare(s.contentOffsetY, 800);
        keyClick(Qt.Key_PageDown); rest(s); compare(s.contentOffsetY, 800);
        keyClick(Qt.Key_Home); rest(s); compare(s.contentOffsetY, 0);
        keyClick(Qt.Key_Down, Qt.ControlModifier); rest(s); compare(s.contentOffsetY, 800);
    }
    function test_disabled() {
        const s = make(plain, { scrollDisabled: true });
        mouseWheel(s, 50, 50, 0, -120); s.forceActiveFocus(); keyClick(Qt.Key_End); compare(s.contentOffsetY, 0);
    }
    function test_reduceMotionJumps() {
        Theme.reduceMotion = true; const s = make(plain); s.scrollToEdge("bottom"); compare(s.contentOffsetY, 800); compare(s.scrollPhase, "idle");
    }
    function test_dragRubberAndClick() {
        const s = make(plain, { dragWithMouse: true });
        mouseClick(s, 50, 50); compare(s.hits, 1);
        mousePress(s, 50, 50); for (let i = 1; i <= 10; i++) mouseMove(s, 50, 50 + i * 10);
        verify(s.contentOffsetY < -20, "pulled past the edge: " + s.contentOffsetY); verify(s.contentOffsetY > -100, "with resistance");
        mouseRelease(s, 50, 150); rest(s); compare(s.contentOffsetY, 0); compare(s.hits, 1);
        mousePress(s, 50, 150); for (let i = 1; i <= 8; i++) mouseMove(s, 50, 150 - i * 10, 8);
        const at = s.contentOffsetY; verify(Math.abs(at - 80) <= 12, "follows the pointer: " + at);
        mouseRelease(s, 50, 70); rest(s); verify(s.contentOffsetY > at, "goes on after release");
    }
    function test_scrollTo() {
        const s = make(plain);
        s.scrollTo(s.column.children[10], 0.5, true); compare(s.scrollPhase, "animating"); rest(s); compare(s.contentOffsetY, 500 - 75);
        s.scrollTo(s.column.children[10], undefined, true); rest(s); compare(s.contentOffsetY, 425); // Already seen: stays
        s.scrollTo(s.column.children[19], 1, false); compare(s.contentOffsetY, 800);
        fuzzyCompare(s.visibleFraction(s.column.children[19]), 1, 0.001); compare(s.visibleFraction(s.column.children[0]), 0);
    }
    function test_bar() {
        const s = make(plain, { scrollIndicators: "visible" });
        compare(s.viewWidth, 185);
        mousePress(s, 192, 20); mouseMove(s, 192, 60); verify(s.contentOffsetY > 150); mouseMove(s, 192, 500); compare(s.contentOffsetY, 800);
        mouseRelease(s, 192, 500); compare(s.scrollPhase, "idle");
        mouseClick(s, 192, 10); rest(s); compare(s.contentOffsetY, 620); // A click on the track is a page
    }
    function test_paging() {
        const s = make(plain, { scrollTargetBehavior: "paging" }); s.forceActiveFocus();
        keyClick(Qt.Key_PageDown); rest(s); compare(s.contentOffsetY, 200);
        s.vertical.begin(); s.vertical.drag(30, 0); s.vertical.release(5000); rest(s); compare(s.contentOffsetY, 400);
        s.vertical.begin(); s.vertical.drag(30, 0); s.vertical.release(0); rest(s); compare(s.contentOffsetY, 400);
    }
    function test_viewAligned() {
        const s = make(strip, { scrollTargetBehavior: "viewAligned" });
        s.horizontal.begin(); s.horizontal.drag(60, 0); s.horizontal.release(0); rest(s); compare(s.contentOffsetX, 90);
        s.forceActiveFocus(); keyClick(Qt.Key_Right); rest(s); compare(s.contentOffsetX, 180);
        keyClick(Qt.Key_Left); keyClick(Qt.Key_Left); rest(s); compare(s.contentOffsetX, 0);
        compare(s.transitionPhase(s.row.children[0]), 0); compare(s.transitionPhase(s.row.children[5]), 1);
    }
    function test_nested() {
        const s = make(nested);
        mouseWheel(s, 20, 20, 0, -120); rest(s.inner); compare(s.inner.contentOffsetY, 56); compare(s.contentOffsetY, 0);
        mouseWheel(s, 20, 20, 0, -120); rest(s.inner); compare(s.inner.contentOffsetY, 60);
        mouseWheel(s, 20, 20, 0, -120); rest(s); compare(s.contentOffsetY, 56); // The inner one is at its end
    }
    function test_refresh() {
        const s = make(plain, { refreshable: true }); s.forceActiveFocus();
        s.vertical.begin(); s.vertical.drag(-200, 0); s.vertical.release(0); compare(s.refreshes, 1); verify(s.refreshing);
        rest(s); compare(s.contentOffsetY, -44); s.refresh(); compare(s.refreshes, 1);
        s.refreshing = false; rest(s); compare(s.contentOffsetY, 0);
        keyClick(Qt.Key_R, Qt.ControlModifier); compare(s.refreshes, 2);
    }
    function test_anchor() {
        const s = make(plain, { defaultScrollAnchor: 1 }); compare(s.contentOffsetY, 800);
        s.contentHeight = 1100; compare(s.contentOffsetY, 900); // A new message stays in sight
    }
    function test_zoom() {
        const s = make(sheet); s.zoomTo(2, 100, 100, false);
        compare(s.zoomScale, 2); compare(s.contentOffsetX, 100); compare(s.contentOffsetY, 100);
        s.zoomTo(99, 0, 0, false); compare(s.zoomScale, 4); s.forceActiveFocus(); keyClick(Qt.Key_0, Qt.ControlModifier); tryCompare(s, "zoomScale", 1); compare(s.contentOffsetX, 0);
        mouseDoubleClickSequence(s, 50, 50); tryCompare(s, "zoomScale", 2);
    }
    function test_margins() {
        const s = make(plain, { contentMargins: { top: 30, bottom: 20, leading: 10 } });
        compare(s.contentOffsetY, -30); s.scrollToEdge("bottom"); rest(s); compare(s.contentOffsetY, 820);
    }
    function test_insideGalleryPage() { // The page is a Flickable: it must not steal the drag, and must get the wheel at the end
        const s = make(onPage), p = s.inner.mapToItem(s, 50, 100);
        mousePress(s, p.x, p.y); for (let i = 1; i <= 8; i++) mouseMove(s, p.x, p.y - i * 8, 10); verify(s.inner.contentOffsetY > 40, "inner " + s.inner.contentOffsetY); compare(s.contentY, 0); mouseRelease(s, p.x, p.y - 64); rest(s.inner);
        s.inner.scrollToPoint(0, 10000, false); wait(200); mouseWheel(s, p.x, p.y, 0, -120); tryVerify(() => s.contentY > 10);
    }
    function test_bars() { const s = make(edged); compare(s.contentOffsetY, -40); compare(s.topInset, 40); s.scrollToEdge("bottom"); rest(s); verify(s.contentOffsetY > 400); }
}
