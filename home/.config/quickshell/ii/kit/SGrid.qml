import QtQuick

/**
 * Grid { GridRow { … } }. Columns get the width of their widest cell. A child that is not SGridRow takes the whole line.
 * A cell may have: gridCellColumns, gridCellAnchor ({ x, y } from 0 to 1), gridCellUnsizedAxes ("horizontal", "vertical"), gridColumnAlignment, flexible.
 */
Item {
    id: root
    property string alignment: "center" // topLeading, top, … center … bottomTrailing
    property real horizontalSpacing: 8
    property real verticalSpacing: 8
    property real proposedWidth: Infinity
    property bool animated: true
    implicitWidth: plan.width
    implicitHeight: plan.height
    readonly property var plan: arrange()
    onPlanChanged: Qt.callLater(place)
    Component.onCompleted: place()
    SLayoutMover { id: mover; animated: root.animated }
    function side(name: string, horizontal: bool): real { const n = name.toLowerCase(); return (horizontal ? n.includes("leading") : n.includes("top")) ? 0 : (horizontal ? n.includes("trailing") : n.includes("bottom")) ? 1 : 0.5; }
    function arrange(): var {
        const wide = c => c.implicitWidth > 0 ? c.implicitWidth : c.width, tall = c => c.implicitHeight > 0 ? c.implicitHeight : c.height;
        const loose = (c, axis) => String(c.gridCellUnsizedAxes ?? "").includes(axis);
        const rows = Array.from(children).filter(r => r.visible && !(r instanceof Repeater)).map(r => {
            if (!(r instanceof SGridRow)) return { item: r, whole: true, cells: [], height: tall(r) };
            let at = 0;
            const cells = Array.from(r.children).filter(c => c.visible && !(c instanceof Repeater)).map(c => { const one = { item: c, at, span: c.gridCellColumns ?? 1, w: loose(c, "horizontal") ? 0 : wide(c), h: tall(c) }; at += one.span; return one; });
            return { item: r, whole: false, cells, alignment: r.alignment, height: Math.max(0, ...cells.map(c => loose(c.item, "vertical") ? 0 : c.h)) };
        });
        const count = Math.max(1, ...rows.map(r => r.cells.reduce((n, c) => n + c.span, 0))), widths = Array(count).fill(0), grows = Array(count).fill(false), sides = Array(count).fill(null);
        for (const r of rows) for (const c of r.cells) {
            if (c.span === 1) { widths[c.at] = Math.max(widths[c.at], c.w); if (c.item.flexible) grows[c.at] = true; }
            if (c.item.gridColumnAlignment) sides[c.at] = side(c.item.gridColumnAlignment, true);
        }
        const sum = (from, n) => widths.slice(from, from + n).reduce((a, b) => a + b, 0) + horizontalSpacing * (n - 1);
        for (const r of rows) for (const c of r.cells) if (c.span > 1) { const lack = c.w - sum(c.at, c.span); if (lack > 0) for (let i = 0; i < c.span; i++) widths[c.at + i] += lack / c.span; }
        const free = proposedWidth - sum(0, count), takers = grows.filter(g => g).length;
        if (isFinite(proposedWidth) && takers && free > 0) grows.forEach((g, i) => { if (g) widths[i] += free / takers; });
        const starts = widths.map((w, i) => widths.slice(0, i).reduce((a, b) => a + b, 0) + horizontalSpacing * i), width = Math.max(sum(0, count), 0), out = [];
        let y = 0;
        for (const r of rows) {
            out.push({ item: r.item, x: 0, y, width, height: r.whole ? -1 : r.height });
            for (const c of r.cells) {
                const room = sum(c.at, c.span), own = loose(c.item, "horizontal") || c.item.flexible ? room : Math.min(c.w, room), h = loose(c.item, "vertical") ? r.height : c.h, a = c.item.gridCellAnchor;
                out.push({ item: c.item, x: starts[c.at] + (room - own) * (a?.x ?? sides[c.at] ?? side(root.alignment, true)), y: (r.height - h) * (a?.y ?? side(r.alignment || root.alignment, false)), width: own, height: h });
            }
            y += r.height + verticalSpacing;
        }
        return { width, height: Math.max(0, y - verticalSpacing), out, columns: widths };
    }
    function place(): void { mover.forget(plan.out.map(o => o.item)); for (const o of plan.out) mover.move(o.item, o.x, o.y, o.width, o.height); }
}
