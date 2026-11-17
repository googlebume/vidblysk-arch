import QtQuick
import QtTest
import "../kit"
import "../kit/SChartMath.js" as M

TestCase {
    id: test
    name: "Charts"; when: windowShown; width: 900; height: 700; visible: true
    property var rows: []
    readonly property var base: ["a", "b", "c", "d"].map((m, i) => ({ m, v: (i + 1) * 10 }))
    readonly property string shots: "/tmp/swiftui-preview/charts/"
    Rectangle { anchors.fill: parent; color: Theme.groupedBg }
    SChart { id: bar; x: 10; y: 10; width: 400; height: 220; label: "Bars"; SBarMark { id: barMark; data: test.rows; x: "m"; y: "v" } }
    SChart {
        id: line; x: 450; y: 10; width: 400; height: 220; selectionMode: "range"; label: "Lines"
        SLineMark { data: [].concat(...["p", "q"].map((s, k) => Array.from({ length: 11 }, (_, i) => ({ x: i, y: i * (k + 1), s })))); x: "x"; y: "y"; foregroundStyleBy: "s" }
    }
    SChart { id: pie; x: 10; y: 250; width: 200; height: 200; label: "Pie"; legend: "hidden"; SSectorMark { data: [{ n: "a", v: 25 }, { n: "b", v: 25 }, { n: "c", v: 50 }]; angle: "v"; foregroundStyleBy: "n" } }
    SChart { id: wide; x: 230; y: 250; width: 400; height: 200; label: "Wide"; visibleDomain: 10; scrollSnap: 5; SBarMark { data: Array.from({ length: 50 }, (_, i) => ({ x: "k" + i, y: 5 + i % 7 })); x: "x"; y: "y" } }
    SChart { id: heat; x: 650; y: 250; width: 200; height: 200; label: "Heat"; SRectangleMark { data: [].concat(...["r1", "r2", "r3"].map((r, k) => ["c1", "c2", "c3"].map((c, i) => ({ r, c, n: k * 3 + i })))); x: "c"; y: "r"; colorValue: "n" } }
    SChart { id: flat; x: 10; y: 470; width: 260; height: 180; label: "Rows"; SBarMark { data: test.base; x: "v"; y: "m" } }
    SChart { id: scatter; x: 300; y: 470; width: 260; height: 180; label: "Dots"; SPointMark { data: [{ x: 1, y: 1 }, { x: 5, y: 5 }, { x: 9, y: 2 }]; x: "x"; y: "y" } }

    function init() {
        Theme.reduceMotion = false;
        rows = base; bar.enabled = true; bar.isTable = false; bar.loading = false; barMark.stacking = "standard";
        for (const c of [bar, line, pie, wide, heat, flat, scatter]) { c.selectedIndex = -1; c.range = null; }
        mouseMove(test, 895, 695);
        wait(20);
        tryVerify(() => !bar.moving, 3000);
        wide.moveScroll(0);
    }
    function at(c, i) { return Qt.point(c.stops[i].at * c.contentW - c.scrollX, c.plotFrame.height / 2); }

    function test_ticks() {
        compare(M.linearTicks(0, 100, 5), [0, 20, 40, 60, 80, 100]);
        compare(M.linearTicks(-1, 1, 4), [-1, -0.5, 0, 0.5, 1]);
        compare(M.logTicks(1, 10000, 5), [1, 10, 100, 1000, 10000]);
        const d = M.dateTicks(new Date(2026, 0, 1).getTime(), new Date(2026, 6, 1).getTime(), 6);
        compare(d.unit, "month"); compare(new Date(d.values[1]).getMonth(), 1);
        compare(M.numberBins([], 5).length, 0);
        compare(M.numberBins([1, 1, 1], 5).reduce((t, b) => t + b.count, 0), 3);
        compare(M.numberBins([0, 5, 10], 5).reduce((t, b) => t + b.count, 0), 3);
        compare(M.dateBins([new Date(2026, 0, 1), new Date(2026, 0, 30), new Date(2026, 1, 2)], "month").map(b => b.count), [2, 1]);
    }
    function test_scales() {
        const log = M.scale([1, 1000], { type: "log" });
        fuzzyCompare(log.to(10), 1 / 3, 1e-6); fuzzyCompare(log.from(1 / 3), 10, 1e-6); verify(isNaN(log.to(0)));
        const c = M.scale(["a", "b", "a"], {});
        compare(c.cats.length, 2); compare(c.to("b"), 0.75); compare(c.from(0.1), "a");
        const r = M.scale([0, 10], { reversed: true });
        compare(r.to(0), 1); compare(r.from(1), 0);
        const same = M.scale([5, 5], {});
        verify(same.hi > same.lo);
    }
    function test_stacking() {
        const data = [{ m: "a", s: "p", v: 10 }, { m: "a", s: "q", v: 30 }, { m: "a", s: "r", v: -5 }];
        const mark = { type: "bar", data, x: "m", y: "v", foregroundStyleBy: "s", series: "", stacking: "standard", symbolSize: 8 };
        let r = M.build([mark], { x: {}, y: {} });
        compare(r.els[1].row.v0, 10); compare(r.els[1].row.v1, 40); compare(r.els[2].row.v1, -5);
        r = M.build([Object.assign({}, mark, { stacking: "normalized", data: data.slice(0, 2) })], { x: {}, y: {} });
        compare(r.els[0].row.v1, 0.25); compare(r.els[1].row.v1, 1); compare(r.stops[0].rows[1].value, 30); // The callout tells the real number
        r = M.build([Object.assign({}, mark, { stacking: "grouped" })], { x: {}, y: {} });
        compare(r.els[0].v[4], 3); compare(r.els[0].v[3], -1);
    }
    function test_monotoneStaysInside() {
        const p = [[0, 0], [10, 0], [20, 100], [30, 100]], nums = M.linePath(p, "monotone", 0).match(/-?[\d.]+/g).map(Number);
        for (let i = 1; i < nums.length; i += 2) verify(nums[i] >= 0 && nums[i] <= 100);
    }
    function test_hoverSelects() {
        const p = at(bar, 2);
        mouseMove(bar.plotFrame, p.x, p.y);
        compare(bar.selectedValue, "c");
        verify(bar.stopText(bar.selected).includes("30"));
        mouseMove(test, 895, 695);
        compare(bar.selectedIndex, -1);
    }
    function test_keyboard() {
        bar.plotFrame.forceActiveFocus(Qt.TabFocusReason);
        verify(bar.plotFrame.byKeyboard);
        keyClick(Qt.Key_Right); compare(bar.selectedValue, "a");
        keyClick(Qt.Key_Left); compare(bar.selectedValue, "a"); // Stops at the edge
        keyClick(Qt.Key_End); compare(bar.selectedValue, "d");
        keyClick(Qt.Key_Right); compare(bar.selectedValue, "d");
        keyClick(Qt.Key_Home); compare(bar.selectedValue, "a");
        keyClick(Qt.Key_Escape); compare(bar.selectedIndex, -1);
        flat.plotFrame.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Down); keyClick(Qt.Key_Down); compare(flat.selectedValue, "b"); // Down is the next row
        keyClick(Qt.Key_Up); compare(flat.selectedValue, "a");
        heat.plotFrame.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Right); keyClick(Qt.Key_Right); compare(heat.selected.value, "c2");
        keyClick(Qt.Key_Down); compare(heat.selected.y, "r2"); compare(heat.selected.value, "c2");
        pie.plotFrame.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Right); keyClick(Qt.Key_Left); compare(pie.selectedSeries, "c"); // Around the circle
    }
    function test_nearestPoint() {
        const v = scatter.stops[1].el.v;
        mouseMove(scatter.plotFrame, v[0] * scatter.contentW + 14, (1 - v[1]) * scatter.plotFrame.height + 9);
        compare(scatter.selectedIndex, 1);
    }
    function test_rangeByDragAndKeys() {
        const a = at(line, 2), b = at(line, 7);
        mousePress(line.plotFrame, a.x, a.y); mouseMove(line.plotFrame, a.x + 30, a.y); mouseMove(line.plotFrame, b.x, b.y); mouseRelease(line.plotFrame, b.x, b.y);
        compare(line.rangeStops.length, 6);
        compare(line.rangeRows()[1].sum, "+10 (+250 %)");
        grabImage(line).save(shots + "t_range.png");
        mouseClick(line.plotFrame, a.x, a.y);
        compare(line.range, null);
        wait(60); // The hover of the drag arrives with the next frame
        line.plotFrame.forceActiveFocus(Qt.TabFocusReason);
        line.select(0);
        keyClick(Qt.Key_Right, Qt.ShiftModifier); keyClick(Qt.Key_Right, Qt.ShiftModifier);
        compare(line.rangeStops.length, 3);
        // A drag past the edge stays at the last value
        mousePress(line.plotFrame, a.x, a.y); mouseMove(line.plotFrame, a.x + 30, a.y); mouseMove(line.plotFrame, 5000, a.y); mouseRelease(line.plotFrame, 5000, a.y);
        compare(line.rangeStops.length, 9);
    }
    function test_animationKeepsSpeed() {
        const h = () => bar.bars[0].h, before = h();
        rows = base.map(d => ({ m: d.m, v: 40 }));
        tryVerify(() => h() > before + 5);
        verify(bar.moving);
        const mid = h();
        rows = base.map(d => ({ m: d.m, v: 5 }));
        wait(1);
        verify(Math.abs(h() - mid) < 60); // Turns from where it is
        tryVerify(() => !bar.moving, 3000);
        rows = base.slice(0, 2);
        tryVerify(() => bar.bars.length === 2 && !bar.moving, 3000);
        rows = [];
        tryVerify(() => bar.empty);
        tryVerify(() => !bar.moving, 3000);
    }
    function test_reduceMotion() {
        Theme.reduceMotion = true;
        rows = base.map(d => ({ m: d.m, v: 40 }));
        wait(5);
        verify(!bar.moving);
        verify(Math.abs(bar.bars[0].h - bar.bars[3].h) < 0.01);
    }
    function test_scrollSnapsAndResists() {
        const p = wide.plotFrame, y = p.height / 2;
        verify(wide.scrollable);
        mousePress(p, 300, y); mouseMove(p, 290, y); mouseMove(p, 200, y); mouseMove(p, 120, y);
        fuzzyCompare(wide.scrollX, 180, 0.5); // Follows the pointer exactly
        mouseRelease(p, 120, y);
        tryVerify(() => { const q = wide.scrollX / (wide.contentW / 50) / 5; return wide.scrollX > 0 && Math.abs(q - Math.round(q)) < 0.001; }, 3000);
        wait(700);
        wide.moveScroll(0);
        mousePress(p, 100, y); mouseMove(p, 110, y); mouseMove(p, 300, y);
        verify(wide.scrollX < 0 && wide.scrollX > -110);
        mouseRelease(p, 300, y);
        tryCompare(wide, "scrollX", 0, 3000);
        p.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_End);
        tryVerify(() => Math.abs(wide.scrollX - wide.scrollEnd) < 1, 3000);
    }
    function test_disabledAndEmpty() {
        bar.enabled = false;
        const p = at(bar, 1);
        mouseMove(bar.plotFrame, p.x, p.y);
        compare(bar.selectedIndex, -1);
        bar.enabled = true;
        rows = []; wait(20);
        keyClick(Qt.Key_Right);
        compare(bar.selectedIndex, -1);
        verify(bar.summary.length > 0);
    }
    function test_selectionSurvivesData() {
        bar.select(1);
        rows = [{ m: "z", v: 3 }].concat(base);
        wait(20);
        compare(bar.selectedValue, "b");
        compare(bar.selectedIndex, 2);
    }
    function test_colorFollowsTheSeries() {
        const q = line.seriesColor("q");
        line.seriesColor("new");
        verify(Qt.colorEqual(line.seriesColor("q"), q));
        verify(!Qt.colorEqual(line.seriesColor("p"), q));
    }
    function test_table() {
        bar.isTable = true;
        wait(50);
        grabImage(bar).save(shots + "t_table.png");
        verify(!bar.plotFrame.visible);
    }
    function test_pictures() {
        bar.select(1); pie.select(2); heat.select(4); flat.select(1); scatter.select(0); line.select(5);
        wait(700);
        grabImage(test).save(shots + "t_all.png");
        verify(true);
    }
}
