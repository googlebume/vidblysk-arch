import QtQuick

/**
 * AnyLayout and the Layout protocol. `layout`: hstack, vstack, zstack, flow, radial, or give your own `placeSubviews`. A change moves the children with a spring.
 * Children tell their size with implicitWidth and implicitHeight. A child may have: layoutPriority, flexible (.frame(maxWidth: .infinity)),
 * minimumWidth, minLength (Spacer), alignmentGuide: d => number, layoutValue.
 * `proposedWidth` is what the parent offers, the size of the result is `implicitWidth`.
 */
Item {
    id: root
    property string layout: "hstack"
    property string alignment: "center" // leading, center, trailing, top, bottom, firstTextBaseline; for zstack also topLeading and so on
    property real spacing: 8
    property real lineSpacing: spacing // flow
    property real proposedWidth: Infinity
    property real proposedHeight: Infinity
    property var placeSubviews: null // (subviews, proposal, cache) => { width, height, places: [{ x, y, width, height }] }
    property bool animated: true
    readonly property alias mover: mover
    readonly property var subviews: Array.from(children).filter(c => c.visible && !(c instanceof Repeater)).map(c => {
        const width = c.implicitWidth > 0 || c.minLength !== undefined ? c.implicitWidth : c.width, height = c.implicitHeight > 0 || c.minLength !== undefined ? c.implicitHeight : c.height;
        return { item: c, width, height, priority: c.layoutPriority ?? 0, flexible: c.flexible === true, spacer: c.minLength !== undefined, least: c.minLength ?? c.minimumWidth ?? 0, baseline: c.baselineOffset > 0 ? c.baselineOffset : height, value: c.layoutValue };
    })
    readonly property var result: (placeSubviews ?? algorithms[layout] ?? hstack)(subviews, { width: proposedWidth, height: proposedHeight })
    readonly property var algorithms: ({ hstack, vstack, zstack, flow, radial })
    implicitWidth: result.width
    implicitHeight: result.height
    onResultChanged: Qt.callLater(place)
    Component.onCompleted: place()
    function place(): void {
        mover.forget(subviews.map(s => s.item));
        result.places.forEach((p, i) => { if (subviews[i]) mover.move(subviews[i].item, p.x, p.y, p.width ?? -1, p.height ?? -1); });
    }
    SLayoutMover { id: mover; animated: root.animated }

    /** Where the line of the alignment crosses a view, from its start. An own guide wins */
    function guide(s: var, name: string, horizontal: bool): real {
        const size = horizontal ? s.width : s.height;
        if (typeof s.item.alignmentGuide === "function") return s.item.alignmentGuide({ width: s.width, height: s.height, center: size / 2, firstTextBaseline: s.baseline });
        const n = name.toLowerCase();
        if (n === "firsttextbaseline") return s.baseline;
        if (horizontal ? n.includes("leading") : n.includes("top")) return 0;
        if (horizontal ? n.includes("trailing") : n.includes("bottom")) return size;
        return size / 2;
    }
    function across(list: var, horizontal: bool): var { // Lines up in the other direction: [places, size]
        const g = list.map(s => guide(s, alignment, horizontal)), line = Math.max(0, ...g);
        return [g.map(v => line - v), Math.max(0, ...list.map((s, i) => line - g[i] + (horizontal ? s.width : s.height)))];
    }
    function along(list: var, room: real, key: string): var { // Lengths in the main direction: shrink the least important, then give the rest to spacers
        const sizes = list.map(s => s.spacer ? s.least : s[key]), gaps = spacing * Math.max(0, list.length - 1);
        if (!isFinite(room)) return sizes;
        let extra = room - gaps - sizes.reduce((a, b) => a + b, 0);
        if (extra < 0) {
            for (const p of [...new Set(list.map(s => s.priority))].sort((a, b) => a - b)) {
                const some = list.map((s, i) => i).filter(i => list[i].priority === p && !list[i].spacer), can = some.reduce((a, i) => a + Math.max(0, sizes[i] - list[i].least), 0);
                const take = Math.min(can, -extra);
                if (can > 0) for (const i of some) sizes[i] -= Math.max(0, sizes[i] - list[i].least) / can * take;
                extra += take;
                if (extra >= -0.01) break;
            }
            return sizes;
        }
        const takers = list.map((s, i) => i).filter(i => list[i].flexible || list[i].spacer);
        for (const i of takers) sizes[i] += extra / takers.length;
        return sizes;
    }
    function hstack(list: var, room: var): var {
        const w = along(list, room.width, "width"), [ys, height] = across(list, false);
        let x = 0;
        const places = list.map((s, i) => { const p = { x, y: ys[i], width: w[i] }; x += w[i] + spacing; return p; });
        return { width: Math.max(0, x - spacing), height, places };
    }
    function vstack(list: var, room: var): var {
        const h = along(list, room.height, "height"), wide = isFinite(room.width) && list.some(s => s.flexible), sized = list.map(s => Object.assign({}, s, { width: s.flexible && isFinite(room.width) ? room.width : Math.min(s.width, room.width) }));
        const [xs, width] = across(sized, true);
        let y = 0;
        const places = sized.map((s, i) => { const p = { x: xs[i], y, width: s.width, height: h[i] }; y += h[i] + spacing; return p; });
        return { width: wide ? room.width : width, height: Math.max(0, y - spacing), places };
    }
    function zstack(list: var, room: var): var {
        const [xs, width] = across(list, true), [ys, height] = across(list, false);
        return { width, height, places: list.map((s, i) => ({ x: xs[i], y: ys[i], width: s.width })) };
    }
    function flow(list: var, room: var): var {
        const lines = [];
        let line = null;
        list.forEach((s, i) => {
            const w = Math.min(s.width, room.width);
            if (!line || line.w + spacing + w > room.width) lines.push(line = { of: [], w: -spacing, h: 0 });
            line.of.push({ i, w, x: line.w + spacing }); line.w += spacing + w; line.h = Math.max(line.h, s.height);
        });
        const width = Math.max(0, ...lines.map(l => l.w)), places = [];
        let y = 0;
        for (const l of lines) {
            const shift = alignment === "trailing" ? width - l.w : alignment === "center" ? (width - l.w) / 2 : 0;
            for (const c of l.of) places[c.i] = { x: c.x + shift, y: y + (l.h - list[c.i].height) / 2, width: c.w };
            y += l.h + lineSpacing;
        }
        return { width, height: Math.max(0, y - lineSpacing), places };
    }
    function radial(list: var, room: var): var {
        const big = Math.max(0, ...list.map(s => Math.max(s.width, s.height))), size = Math.min(isFinite(room.width) ? room.width : 1e9, isFinite(room.height) ? room.height : 1e9, Math.max(big * 2.6, list.length * (big + spacing) / Math.PI + big));
        const r = (size - big) / 2;
        return { width: size, height: size, places: list.map((s, i) => { const a = i / list.length * 2 * Math.PI - Math.PI / 2; return { x: size / 2 + r * Math.cos(a) - s.width / 2, y: size / 2 + r * Math.sin(a) - s.height / 2, width: s.width }; }) };
    }
}
