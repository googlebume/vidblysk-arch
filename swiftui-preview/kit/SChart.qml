import QtQuick
import QtQuick.Shapes
import "SChartMath.js" as M

/**
 * Chart { … }. Marks are children: `SChart { SBarMark { data: rows; x: "month"; y: "sales" } }`.
 * Geometry is kept in units of the plot and moved by springs, so new data may arrive in the middle of an animation.
 * Hover, drag or the arrow keys select; `isTable` shows the same numbers as a table.
 */
FocusScope {
    id: root
    default property list<QtObject> marks
    property string title
    property string subtitle
    property string label: title // Accessible name
    property var xAxis: ({}) // { type, domain, values, count, format, title, position, hidden, grid, labels, reversed, name }
    property var yAxis: ({}) // The same. position: trailing (default) or leading
    property string legend: "automatic" // automatic, bottom, top, hidden
    property var foregroundStyleScale: ({}) // { "series": color }
    property bool seriesLabels: false // Names at the ends of the lines
    property string selectionMode: "value" // value, range, none
    property bool callout: true
    property bool showsTableButton: false
    property bool isTable: false
    property bool loading: false
    property bool animateChanges: true // false: new numbers are at their places at once. For a live chart, which would else draw without a pause
    property string emptyText: Theme.tr("Немає даних")
    property string emptyNote
    // Scrolling
    property real visibleDomain: 0 // .chartXVisibleDomain(length:): categories, numbers or ms. 0: everything
    property real scrollSnap: 0 // .chartScrollTargetBehavior(.valueAligned(unit:)), the same units
    readonly property bool scrollable: visibleDomain > 0 && model !== null && visibleDomain < model.X.span
    readonly property var scrollPosition: model ? model.X.from(M.clamp(scrollX / Math.max(1, contentW), 0, 1)) : undefined
    property bool clipsPlot: scrollable || xAxis.domain !== undefined || yAxis.domain !== undefined
    // Selection
    property int selectedIndex: -1
    property var range: null // [from, to], indexes of stops
    readonly property var stops: model?.stops ?? []
    readonly property var selected: stops[selectedIndex] ?? null
    readonly property var selectedValue: selected?.value // chartXSelection, chartYSelection
    readonly property string selectedSeries: model?.polar ? selected?.rows[0].name ?? "" : "" // chartAngleSelection
    readonly property var rangeStops: range ? stops.slice(Math.min(range[0], range[1]), Math.max(range[0], range[1]) + 1) : []
    property alias plotOverlay: overlay.data // chartOverlay
    property alias plotBackground: under.data // chartBackground
    readonly property alias plotFrame: plot
    readonly property bool moving: motion.running
    readonly property bool empty: model === null || model.els.length === 0

    property var model: null
    property var anim: ({})
    property bool ready: false
    property var slots: ({}) // A series keeps its color when others come and go
    // What is drawn, in px of the plot
    property var bars: []
    property var paths: []
    property var dots: []
    property var slices: []
    property var rules: []
    property var notes: []
    property var ticksX: []
    property var ticksY: []

    implicitWidth: 420
    implicitHeight: 240 + header.height + (legendRow.visible ? legendRow.height + 8 : 0)
    opacity: enabled ? 1 : Theme.disabledOpacity
    Accessible.role: Accessible.Chart
    Accessible.name: label
    Accessible.description: summary
    Accessible.focusable: true

    // ---- Colors and text

    // The order was picked by the validator of the dataviz skill: neighbors stay apart for color-blind people in all four themes
    readonly property list<string> hues: ["blue", "orange", "teal", "indigo", "green", "purple"]
    readonly property list<string> symbols: ["circle", "square", "triangle", "diamond", "pentagon", "plus", "cross", "asterisk"]
    readonly property var dashes: [[], [5, 3], [1.5, 2.5], [7, 3, 1.5, 3], [10, 4], [3, 2]]
    readonly property color surface: Theme.groupedBg
    readonly property color gridColor: Theme.increaseContrast ? Theme.fillPressed : Theme.separator // The data stays louder than the grid
    function slotOf(name: string): int {
        if (slots[name] === undefined) slots[name] = Object.keys(slots).length;
        return slots[name];
    }
    function seriesColor(name: string): color {
        if (name === "") return Theme.accent;
        const own = foregroundStyleScale[name], i = slotOf(name);
        return own !== undefined ? own : i < hues.length ? Theme.system(hues[i]) : Theme.gray; // No invented hues: the rest is gray
    }
    function heatColor(t: real): color { return Theme.mix(surface, Theme.accent, 0.12 + 0.88 * t); }
    function colorOf(e: var): color {
        const own = marks[e.mark]?.foregroundStyle ?? Theme.accent;
        return own.a > 0 ? own : e.heat >= 0 ? heatColor(e.heat) : e.type === "rule" && e.name === "" ? Theme.label2 : seriesColor(e.name);
    }
    readonly property var locale: Qt.locale("uk_UA")
    function formatNumber(v: real): string {
        if (!isFinite(v)) return "—";
        const a = Math.abs(v), k = a >= 1e6 ? 1e6 : a >= 1e4 ? 1e3 : 1, n = v / k, r = Math.abs(n), places = r >= 100 ? 0 : r >= 1 ? 1 : 3;
        const s = Number(n.toFixed(places)), left = (String(s).split(".")[1] ?? "").length;
        return s.toLocaleString(locale, "f", left).replace(/^-/, "\u2212") + (k === 1e6 ? Theme.tr(" млн") : k === 1e3 ? Theme.tr(" тис.") : "");
    }
    function formatDate(v: var, unit: string): string {
        const d = new Date(typeof v === "number" ? v : v.getTime());
        return d.toLocaleString(locale, unit === "hour" ? "HH:mm" : unit === "month" ? "MMM" : unit === "year" ? "yyyy" : unit === "full" ? "d MMMM yyyy" : "d MMM");
    }
    function format(axis: var, scale: var, v: var, full: bool): string {
        if (v === undefined || v === null) return "";
        if (axis.format) return String(axis.format(scale.type === "date" && typeof v === "number" ? new Date(v) : v));
        if (typeof v === "string") return v;
        if (scale.type === "date") return formatDate(v, full ? (scale.unit === "hour" ? "hour" : "full") : scale.unit);
        const n = Number(v);
        return model?.normalized && scale === (model.mode === "y" ? model.X : model.Y) ? `${Math.round(n * 100)} %` : formatNumber(n);
    }
    function formatX(v: var, full = false): string { return model ? format(xAxis, model.X, v, full) : ""; }
    function formatY(v: var, full = false): string { return model ? format(yAxis, model.Y, v, full) : ""; }
    function valueText(row: var): string {
        if (!row || !model) return "";
        const f = model.polar ? v => formatNumber(v) : model.mode === "y" ? v => xAxis.format ? xAxis.format(v) : formatNumber(v) : v => typeof v === "string" ? v : yAxis.format && row.el.heat < 0 ? yAxis.format(v) : formatNumber(v);
        if (row.text) return `${f(row.text[0])} – ${f(row.text[1])}`;
        return f(row.value) + (row.share !== undefined ? ` · ${Math.round(row.share * 100)} %` : "");
    }
    function stopTitle(s: var, named = true): string {
        if (!s || !model) return "";
        if (model.polar) return s.rows[0]?.name ?? "";
        const f = model.mode === "y" ? formatY : formatX, name = (model.mode === "y" ? yAxis.name : xAxis.name) ?? "";
        const text = s.end !== undefined ? `${f(s.value, true)} – ${f(s.end, true)}` : f(s.value, true);
        return (name && named ? name + " " : "") + text + (model.mode === "element" && typeof s.y === "string" ? ", " + s.y : "");
    }
    function stopText(s: var): string { return s ? `${stopTitle(s)}: ` + s.rows.map(r => (r.name && !model.polar ? r.name + " " : "") + valueText(r)).join(", ") : ""; }
    readonly property string summary: {
        if (empty) return emptyText;
        const kinds = ({ bar: Theme.tr("стовпчики"), line: Theme.tr("лінія"), area: Theme.tr("область"), point: Theme.tr("точки"), rectangle: Theme.tr("клітинки"), sector: Theme.tr("сектори"), rule: Theme.tr("лінія порогу") });
        const used = Array.from(new Set(model.els.map(e => kinds[e.type]))).join(", ");
        let low = null, high = null;
        for (const s of stops) for (const r of s.rows) if (typeof r.value === "number" && isFinite(r.value)) { if (!low || r.value < low[0]) low = [r.value, s, r]; if (!high || r.value > high[0]) high = [r.value, s, r]; }
        const at = p => `${valueText(p[2])} (${stopTitle(p[1])}${p[2].name && !model.polar ? ", " + p[2].name : ""})`;
        return Theme.tr("Діаграма: %1. Значень: %2.").arg(used).arg(stops.length) + (model.series.length > 1 ? " " + Theme.tr("Серії: %1.").arg(model.series.join(", ")) : "") + (low ? " " + Theme.tr("Найменше %1, найбільше %2.").arg(at(low)).arg(at(high)) : "");
    }
    /** ChartProxy */
    function positionForX(v: var): real { return model.X.to(v) * contentW - scrollX; }
    function positionForY(v: var): real { return (1 - model.Y.to(v)) * plot.height; }
    function valueAtX(px: real): var { return model.X.from(M.clamp((px + scrollX) / contentW, 0, 1)); }
    function valueAtY(py: real): var { return model.Y.from(M.clamp(1 - py / plot.height, 0, 1)); }
    function numberBins(values: var, count: int): var { return M.numberBins(values, count); }
    function dateBins(dates: var, unit: string): var { return M.dateBins(dates, unit); }

    // ---- Build

    readonly property bool sparse: plot.width < 340
    readonly property real zoom: visibleDomain > 0 && model ? Math.max(1, model.X.span / visibleDomain) : 1
    function schedule(): void { Qt.callLater(rebuild); }
    onMarksChanged: schedule()
    onXAxisChanged: schedule()
    onYAxisChanged: schedule()
    onVisibleDomainChanged: schedule()
    onSparseChanged: schedule()
    onForegroundStyleScaleChanged: draw()
    readonly property string look: `${Theme.dark}${Theme.increaseContrast}${Theme.accent}${Theme.textScale}`
    onLookChanged: draw()
    Component.onCompleted: rebuild()
    Instantiator {
        model: root.marks.length
        Connections { required property int index; target: root.marks[index]; function onEdited(): void { root.schedule(); } }
    }

    function rebuild(): void {
        const list = Array.from(marks), old = model;
        const keep = selected ? M.keyOf(selected.value) + (selected.y ?? "") + (old?.polar ? selected.rows[0]?.name ?? "" : "") : null;
        const fit = a => Object.assign({ count: sparse ? 4 : 5 }, a);
        let next = M.build(list, { x: fit(xAxis), y: fit(yAxis) });
        if (visibleDomain > 0 && next.X.span > visibleDomain && !next.X.cats) next = M.build(list, { x: Object.assign(fit(xAxis), { count: fit(xAxis).count * next.X.span / visibleDomain }), y: fit(yAxis) });
        model = next;
        const jump = !ready || Theme.reduceMotion || !animateChanges || !visible, seen = {}, groups = {};
        let late = 0;
        for (const k in anim) { const a = anim[k]; if (a?.el?.group && !a.leaving) groups[a.el.group] = 1; }
        for (const e of next.els) {
            seen[e.key] = 1;
            const to = e.v.concat(1), a = anim[e.key];
            if (a && a.to.length === to.length) { a.to = to; a.el = e; a.leaving = false; continue; }
            const v = to.slice();
            if (e.type === "bar") v[2] = v[1];
            else if (e.type === "sector") v[1] = v[0];
            else if (e.type === "line" || e.type === "area") { if (!groups[e.group]) { v[1] = v[v.length - 2] = isFinite(to[1]) ? next.baseY : NaN; v[v.length - 1] = 0; } }
            else v[v.length - 1] = 0;
            anim[e.key] = { v, to, vel: to.map(() => 0), el: e, leaving: false, wait: e.type === "bar" || e.type === "point" ? Math.min(0.32, late++ * 0.022) : 0 }; // New ones grow one after another
        }
        const alive = {};
        for (const e of next.els) if (e.group) alive[e.group] = 1;
        const ticks = (S, was, name, axis) => {
            for (const t of axis.hidden ? [] : S.ticks) {
                const k = `${name}:${t}`, u = S.to(t), before = was && was.type === S.type ? was.to(t) : NaN;
                if (!isFinite(u) || u < -1e-6 || u > 1 + 1e-6) continue;
                seen[k] = 1;
                if (anim[k]) { anim[k].to = [u, 1]; anim[k].leaving = false; }
                else anim[k] = { v: [isFinite(before) ? before : u, 0], to: [u, 1], vel: [0, 0], tick: name, value: t, leaving: false };
            }
        };
        ticks(next.X, old?.X, "x", xAxis);
        ticks(next.Y, old?.Y, "y", yAxis);
        for (const k in anim) {
            const a = anim[k];
            if (seen[k]) continue;
            if (jump || (a.el?.group && alive[a.el.group])) { delete anim[k]; continue; } // A line only drops its points
            a.leaving = true;
            if (a.tick) { const S = a.tick === "x" ? next.X : next.Y, u = S.to(a.value); a.to = [isFinite(u) ? u : a.v[0], 0]; continue; }
            a.to = a.to.slice();
            a.to[a.to.length - 1] = 0;
            if (a.el.type === "bar") a.to[2] = a.to[1];
            if (a.el.type === "sector") a.to[1] = a.to[0];
        }
        if (keep !== null) {
            const i = next.stops.findIndex(s => M.keyOf(s.value) + (s.y ?? "") + (next.polar ? s.rows[0]?.name ?? "" : "") === keep);
            if (i !== selectedIndex) selectedIndex = i;
        }
        if (range && (range[0] >= next.stops.length || range[1] >= next.stops.length)) range = null;
        aim();
        if (jump) settle(); else motion.begin();
        if (ready && Theme.reduceMotion && visible) fade.restart();
        if (next.els.length) ready = true;
        moveScroll(scrollX);
        draw();
    }
    function aim(): void { // The chosen slice comes forward
        for (const k in anim) { const a = anim[k]; if (a.el?.type === "sector" && !a.leaving) a.to[3] = a.el.v[3] * (a.el.stop === selectedIndex ? 1 : 0.94); }
    }
    onSelectedIndexChanged: {
        if (!model?.polar) return;
        aim();
        if (Theme.reduceMotion || !visible) { settle(); draw(); } else motion.begin();
    }
    function settle(): void {
        for (const k in anim) { const a = anim[k]; if (a.leaving) delete anim[k]; else { a.v = a.to.slice(); a.vel = a.to.map(() => 0); } }
    }
    onVisibleChanged: if (!visible && motion.running) { motion.running = false; settle(); draw(); }

    NumberAnimation { id: fade; target: content; property: "opacity"; from: 0.3; to: 1; duration: Theme.duration(120) } // Instead of movement
    FrameAnimation {
        id: motion
        property real last: 0
        function begin(): void { if (!running) { last = 0; running = true; } }
        onTriggered: {
            const dt = Math.min(0.05, last === 0 ? 0.016 : frameTime);
            last = 1;
            root.step(dt / Theme.slow);
        }
    }
    function step(dt: real): void { // Critically damped spring, exact for any length of a frame
        const w = 2 * Math.PI / Math.max(0.05, 0.5 * Theme.springPace), fall = Math.exp(-w * dt);
        let busy = false;
        for (const k in anim) {
            const a = anim[k];
            let still = true;
            if (a.wait > 0 && !a.leaving) { a.wait -= dt; busy = true; continue; }
            for (let i = 0; i < a.to.length; i++) {
                const d = a.v[i] - a.to[i];
                if (!isFinite(d)) { a.v[i] = a.to[i]; a.vel[i] = 0; continue; }
                if (Math.abs(d) < 0.0004 && Math.abs(a.vel[i]) < 0.004) { a.v[i] = a.to[i]; a.vel[i] = 0; continue; }
                const c = a.vel[i] + w * d;
                a.v[i] = a.to[i] + (d + c * dt) * fall;
                a.vel[i] = (a.vel[i] - c * w * dt) * fall;
                still = false;
            }
            if (!still) busy = true; else if (a.leaving) delete anim[k];
        }
        if (!busy) motion.running = false;
        draw();
    }

    // ---- Draw: vectors to px

    function draw(): void {
        if (!model) return;
        const W = contentW, H = plot.height;
        if (W < 2 || H < 2) return;
        const b = [], d = [], sl = [], r = [], n = [], lines = {}, order = [], tx = [], ty = [];
        const list = model.els.map(e => e.key);
        for (const k in anim) if (anim[k].leaving && anim[k].el) list.push(k);
        const R = Math.min(W, H) / 2;
        for (const key of list) {
            const a = anim[key];
            if (!a) continue;
            const e = a.el, v = a.v, m = marks[e.mark], op = v[v.length - 1] * (m?.markOpacity ?? 1);
            if (!m) continue;
            const color = colorOf(e), text = m.annotation && e.d && !a.leaving ? String(m.annotation(e.d) ?? "") : m.annotation && !e.d && !e.row.plotted ? String(m.annotation(null)) : "";
            let box = null;
            if (e.type === "bar") {
                const L = e.horizontal ? H : W, T = e.horizontal ? W : H, band = v[5] * L;
                const slot = e.binned ? Math.max(1, band - 2) : Math.max(1, Math.min(m.maxWidth, (band * m.widthRatio - 2 * (v[4] - 1)) / v[4])), c = v[0] * L * (e.horizontal ? -1 : 1) + (e.horizontal ? L : 0) + v[3] * (slot + 2);
                let from = v[1] * T, to = v[2] * T;
                if (e.touching && Math.abs(to - from) > 3) from += to > from ? 2 : -2; // Surface between the segments
                const low = Math.min(from, to), size = Math.max(Math.abs(to - from), e.value === 0 ? 0 : 1);
                const rad = Math.min(m.cornerRadius, slot / 2, size), end = e.cap !== "none" ? rad : 0, start = e.cap === "both" ? rad : 0, up = to >= from;
                box = e.horizontal ? { x: low, y: c - slot / 2, w: size, h: slot, tl: up ? start : end, bl: up ? start : end, tr: up ? end : start, br: up ? end : start }
                    : { x: c - slot / 2, y: T - low - size, w: slot, h: size, tl: up ? end : start, tr: up ? end : start, bl: up ? start : end, br: up ? start : end };
                b.push(Object.assign(box, { color, op, stop: e.stop, plain: false }));
            } else if (e.type === "rectangle") {
                const gap = e.plain || m.xStart ? 0 : 1, rad = e.plain ? 0 : m.cornerRadius;
                box = { x: v[0] * W + gap, y: (1 - v[3]) * H + gap, w: Math.max(1, (v[2] - v[0]) * W - gap * 2), h: Math.max(1, (v[3] - v[1]) * H - gap * 2), tl: rad, tr: rad, bl: rad, br: rad, color, op, stop: e.stop, plain: !!e.plain };
                b.push(box);
            } else if (e.type === "point") {
                box = { x: v[0] * W, y: (1 - v[1]) * H, w: 0, h: 0 };
                d.push({ x: box.x, y: box.y, size: v[2], color, op, stop: e.stop, fast: m.vectorized, symbol: m.symbol === "by" ? symbols[slotOf(e.name) % 8] : m.symbol || "circle" });
            } else if (e.type === "rule") {
                r.push({ x0: v[0] * W, y0: (1 - v[1]) * H, x1: v[2] * W, y1: (1 - v[3]) * H, color, op, width: m.lineWidth, dash: m.dash });
                box = { x: Math.abs(v[0] - v[2]) < 0.001 ? v[0] * W : W, y: (1 - Math.max(v[1], v[3])) * H, w: 0, h: 0, rule: true, upright: Math.abs(v[0] - v[2]) < 0.001 };
            } else if (e.type === "sector") {
                const round = Math.min(m.cornerRadius, (v[3] - v[2]) * R / 3, (v[1] - v[0]) * Math.PI / 180 * v[3] * R / 4); // A round pen around a smaller slice
                sl.push({ path: M.sectorPath(W / 2, H / 2, v[2] > 0 ? v[2] * R + round : 0, v[3] * R - round, v[0], v[1], m.angularInset + round), round, color, op, stop: e.stop });
                const mid = (v[0] + v[1]) / 2 * Math.PI / 180, q = (v[2] > 0 ? (v[2] + v[3]) / 2 : 0.66 * v[3]) * R;
                box = { x: W / 2 + q * Math.sin(mid), y: H / 2 - q * Math.cos(mid), w: 0, h: 0, room: (v[1] - v[0]) * Math.PI / 180 * q };
            } else { // line, area
                let g = lines[e.group];
                if (!g) { g = lines[e.group] = { e, m, color, op, runs: [[]] }; order.push(g); }
                if (e.gap) { if (g.runs[g.runs.length - 1].length) g.runs.push([]); continue; }
                const y = (1 - v[v.length - 2]) * H, p = [v[0] * W, y, (1 - v[1]) * H];
                g.runs[g.runs.length - 1].push(p);
                g.last = p; g.op = op;
                if (m.symbol && !e.row.plotted) d.push({ x: p[0], y, size: m.symbolSize, color, op, stop: e.stop, fast: false, symbol: m.symbol === "by" ? symbols[slotOf(e.name) % 8] : m.symbol });
                box = { x: p[0], y, w: 0, h: 0 };
            }
            if (text && box) note(n, e, m, text, box, color, op, W, H);
        }
        const ends = [];
        for (const g of order) {
            const m = g.m, area = g.e.type === "area", kind = m.interpolationMethod, tension = m.tension;
            const path = g.runs.map(p => area ? M.areaPath(p.map(q => [q[0], q[1]]), p.map(q => [q[0], q[2]]), kind, tension) : M.linePath(p, kind, tension)).join("");
            g.out = { path, area, color: g.color, op: g.op, width: m.lineWidth, stacked: area && g.e.stacked && m.stacking !== "unstacked", gradient: m.gradientFill,
                dash: m.dashBySeries ? dashes[slotOf(g.e.name) % dashes.length] : m.dash };
            if (seriesLabels && g.last && g.e.name && (!area || g.e.stacked)) ends.push({ text: g.e.name, x: g.last[0], y: area ? (g.last[1] + g.last[2]) / 2 : g.last[1], at: 0, color: g.color, op: g.op });
        }
        // Names that would overlap move apart and keep a leader to their line
        ends.sort((p, q) => p.y - q.y);
        const step = metrics.height;
        ends.forEach((p, i) => p.at = i ? Math.max(p.y, ends[i - 1].at + step) : Math.max(p.y, step / 2));
        for (let i = ends.length - 1, limit = H - step / 2; i >= 0; i--) { ends[i].at = Math.min(ends[i].at, limit); limit = ends[i].at - step; }
        // Axes
        const stepX = model.X.cats ? Math.max(1, Math.ceil((widestX + 8) / Math.max(1, model.X.band * W))) : 1;
        for (const k in anim) {
            const a = anim[k];
            if (!a.tick) continue;
            const S = a.tick === "x" ? model.X : model.Y;
            if (a.tick === "x") {
                const i = S.cats ? S.cats.indexOf(String(a.value)) : 0;
                tx.push({ at: a.v[0] * W, op: a.v[1], text: i >= 0 && i % stepX === 0 ? formatX(S.cats ? String(a.value) : a.value) : "", value: a.value });
            } else ty.push({ at: (1 - a.v[0]) * H, op: a.v[1], text: formatY(S.cats ? String(a.value) : a.value), zero: !S.cats && Number(a.value) === 0 });
        }
        if (!model.X.cats) { // Labels that touch the previous one are left out
            tx.sort((p, q) => p.at - q.at);
            let free = -Infinity;
            const beside = model.X.type === "date";
            for (const t of tx) {
                const w = metrics.advanceWidth(t.text), x = beside ? t.at + 4 : t.at - w / 2;
                if (x < free || (beside && x + w > W + sideRoom)) t.text = ""; else free = x + w + 8;
                t.beside = beside;
            }
        }
        bars = b; dots = d; slices = sl; rules = r; notes = n; paths = order.map(g => g.out); ticksX = tx; ticksY = ty; nameEnds = ends;
        cloud.item?.requestPaint();
    }
    property var nameEnds: []
    function note(out: var, e: var, m: var, text: string, box: var, color: color, op: real, W: real, H: real): void {
        const w = metrics.advanceWidth(text), h = metrics.height;
        let where = m.annotationPosition;
        if (where === "automatic") where = e.type === "sector" || e.type === "rectangle" || e.touching || e.cap === "none" ? "overlay" : e.type === "bar" && e.horizontal ? "trailing" : "top";
        let x = box.x + box.w / 2 - w / 2, y = box.y + box.h / 2 - h / 2, ink = Theme.label2;
        if (where === "overlay") {
            if (box.room !== undefined ? box.room < w + 6 : box.w && (box.w < w + 6 || box.h < h)) return; // Does not fit: the callout and the table have it
            ink = Theme.onColor(color);
        }
        const low = typeof e.value === "number" && e.value < 0;
        if (where === "top") y = low && e.type === "bar" ? box.y + box.h + 2 : box.y - h - (e.type === "point" ? m.symbolSize / 2 + 1 : 2);
        if (where === "bottom") y = box.y + box.h + (e.type === "point" ? m.symbolSize / 2 + 1 : 2);
        if (where === "trailing") x = low ? box.x - w - 5 : box.x + box.w + 5 + (e.type === "point" ? m.symbolSize / 2 : 0);
        if (where === "leading") x = box.x - w - 5;
        if (box.rule) { x = box.upright ? box.x + 4 : W - w - 2; y = box.upright ? 0 : box.y - h - 1 < -topRoom ? box.y + 2 : box.y - h - 1; ink = Theme.label; }
        out.push({ x: M.clamp(x, box.upright ? 0 : -4, Math.max(0, W - w + (e.horizontal ? sideRoom : 2))), y: Math.max(-topRoom, y), text, ink, op, plate: !!box.rule });
    }

    // ---- Layout

    FontMetrics { id: metrics; font.family: Theme.fontFamily; font.pixelSize: Theme.textSize("caption") }
    function widest(scale: var, f: var): real { let w = 0; for (const t of scale?.ticks ?? []) w = Math.max(w, metrics.advanceWidth(f(t))); return Math.ceil(w); }
    readonly property bool polar: model?.polar ?? false
    readonly property bool plain: polar || empty
    readonly property string yPosition: yAxis.position ?? (model?.Y.cats || seriesLabels ? "leading" : "trailing")
    readonly property real widestX: { look; return model && !plain && xAxis.labels !== false ? widest(model.X, formatX) : 0; }
    readonly property real gutter: { look; return plain || yAxis.hidden || yAxis.labels === false ? 0 : widest(model.Y, formatY) + 8; }
    readonly property bool annotated: { for (const m of marks) if (m.annotation) return true; return false; }
    readonly property real topRoom: plain ? 0 : (annotated ? metrics.height + 4 : 8) + (yAxis.title ? metrics.height + 6 : 0)
    readonly property real namesRoom: { if (!seriesLabels || !model) return 0; let w = 0; for (const s of model.series) w = Math.max(w, metrics.advanceWidth(s)); return Math.ceil(w) + 16; }
    readonly property real barNames: annotated && model?.mode === "y" ? 52 : 0
    readonly property real sideRoom: (yPosition === "trailing" ? gutter : 0) + barNames
    readonly property real bottomRoom: plain || xAxis.hidden ? 0 : (xAxis.labels === false ? 2 : metrics.height + 6) + (xAxis.title ? metrics.height + 3 : 0)
    readonly property real contentW: plot.width * (scrollable ? model.X.span / visibleDomain : 1)

    Item {
        id: header
        width: parent.width
        height: root.title !== "" || root.subtitle !== "" || root.showsTableButton ? Math.max(words.height, tableButton.visible ? tableButton.height : 0) + 10 : 0
        Column {
            id: words
            width: parent.width - (tableButton.visible ? tableButton.width + 10 : 0)
            spacing: 1
            SText { visible: text !== ""; width: parent.width; text: root.title; style: "headline"; elide: Text.ElideRight }
            SText { visible: text !== ""; width: parent.width; text: root.subtitle; style: "callout"; level: "secondary"; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight }
        }
        Loader {
            id: tableButton
            visible: root.showsTableButton
            active: visible
            anchors.right: parent.right
            sourceComponent: SButton {
                icon: root.isTable ? "bar_chart" : "table_rows"
                label: root.isTable ? Theme.tr("Показати діаграму") : Theme.tr("Показати таблицю")
                buttonStyle: "borderless"
                onTriggered: root.isTable = !root.isTable
            }
        }
    }
    Flow {
        id: legendRow
        readonly property var heat: root.empty ? null : root.model.heat
        readonly property bool wanted: root.legend !== "hidden" && !root.empty && (heat !== null || root.model.series.length > 1 && !(root.legend === "automatic" && root.seriesLabels))
        visible: wanted && !root.isTable
        y: root.legend === "top" ? header.height : root.height - height
        width: parent.width
        spacing: 12
        Row { // Scale of a heat map
            visible: legendRow.heat !== null
            spacing: 6
            SText { text: legendRow.heat ? root.formatNumber(legendRow.heat[0]) : ""; style: "caption"; level: "secondary" }
            Rectangle {
                width: 120; height: 8; radius: 4; anchors.verticalCenter: parent.verticalCenter
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: root.heatColor(0) } GradientStop { position: 1; color: root.heatColor(1) } }
            }
            SText { text: legendRow.heat ? root.formatNumber(legendRow.heat[1]) : ""; style: "caption"; level: "secondary" }
        }
        Repeater {
            model: legendRow.wanted && root.model.series.length > 1 ? root.model.series : []
            Row {
                id: entry
                required property string modelData
                readonly property var mark: { for (const e of root.model.els) if (e.name === modelData) return root.marks[e.mark]; return null; }
                spacing: 5
                readonly property color ink: { root.look; return mark && mark.foregroundStyle.a > 0 ? mark.foregroundStyle : root.seriesColor(modelData); }
                readonly property bool line: mark?.type === "line" && mark.symbol === ""
                Rectangle { visible: entry.line; anchors.verticalCenter: parent.verticalCenter; width: 12; height: 3; radius: 1.5; color: entry.ink }
                SChartSymbol { visible: !entry.line; anchors.verticalCenter: parent.verticalCenter; size: 8; color: entry.ink; opacity: Math.max(0.4, entry.mark?.markOpacity ?? 1); symbol: entry.mark?.symbol === "by" ? root.symbols[root.slotOf(entry.modelData) % 8] : "circle" }
                SText { text: entry.modelData; style: "caption"; level: "secondary" }
            }
        }
    }

    Item {
        id: body
        readonly property real legendRoom: legendRow.visible ? legendRow.height + 8 : 0
        y: header.height + (root.legend === "top" ? legendRoom : 0)
        width: parent.width
        height: root.height - header.height - legendRoom
        visible: !root.isTable
        opacity: root.loading && !root.empty ? 0.45 : 1 // The old picture stays while the new one is on its way
        Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }

        SText { visible: text !== "" && !root.plain; text: root.yAxis.title ?? ""; style: "caption"; level: "secondary"; x: root.yPosition === "leading" ? 0 : parent.width - width }
        SText { visible: text !== "" && !root.plain; text: root.xAxis.title ?? ""; style: "caption"; level: "secondary"; anchors.bottom: parent.bottom; x: plot.x + (plot.width - width) / 2 }

        Item {
            id: plot
            x: root.yPosition === "leading" ? root.gutter : 0
            y: root.topRoom
            width: Math.max(1, parent.width - root.gutter - root.namesRoom - root.barNames)
            height: Math.max(1, parent.height - root.topRoom - root.bottomRoom)
            activeFocusOnTab: root.selectionMode !== "none" && root.enabled && !root.empty
            onWidthChanged: root.draw()
            onHeightChanged: root.draw()
            property bool byKeyboard: false
            onActiveFocusChanged: { byKeyboard = activeFocus && !area.pressed; if (!activeFocus && !area.containsMouse) root.selectedIndex = -1; }
            Accessible.role: Accessible.Graphic
            Accessible.name: root.label
            Accessible.description: root.selected ? root.stopText(root.selected) : root.summary
            Accessible.focusable: activeFocusOnTab
            Keys.onPressed: event => root.key(event)

            Repeater { // Grid across
                model: root.plain || root.yAxis.grid === false ? 0 : root.ticksY.length
                Rectangle {
                    required property int index
                    readonly property var g: root.ticksY[index]
                    y: Math.round(g?.at ?? 0); width: plot.width; height: 1
                    color: g?.zero ? Theme.controlBorder : root.gridColor
                    opacity: (g?.op ?? 0) * (root.model?.Y.cats ? 0 : 1)
                }
            }
            Item {
                id: view
                x: root.clipsPlot ? 0 : -20; y: root.clipsPlot ? 0 : -20
                width: plot.width - x * 2; height: plot.height - y * 2
                clip: root.clipsPlot
                Item {
                    id: content
                    x: -view.x - root.scrollX; y: -view.y
                    width: root.contentW; height: plot.height
                    Item { id: under; anchors.fill: parent }
                    Repeater { // Grid down
                        model: root.plain || root.xAxis.grid === false || root.model?.X.cats ? 0 : root.ticksX.length
                        Rectangle { required property int index; readonly property var g: root.ticksX[index]; x: Math.round(g?.at ?? 0); width: 1; height: plot.height; color: root.gridColor; opacity: g?.op ?? 0 }
                    }
                    Rectangle { // Range selection
                        visible: root.range !== null && root.rangeStops.length > 0
                        readonly property bool across: root.model?.mode === "y"
                        readonly property real a: root.rangeStops[0]?.at ?? 0
                        readonly property real b: root.rangeStops[root.rangeStops.length - 1]?.at ?? 0
                        readonly property real pad: (across ? root.model?.Y.band ?? 0 : root.model?.X.band ?? 0) / 2
                        x: across ? 0 : (Math.min(a, b) - pad) * root.contentW
                        width: across ? root.contentW : (Math.abs(b - a) + pad * 2) * root.contentW
                        y: across ? (1 - Math.max(a, b) - pad) * plot.height : 0
                        height: across ? (Math.abs(b - a) + pad * 2) * plot.height : plot.height
                        color: Qt.alpha(Theme.accent, 0.14)
                        border.width: 1; border.color: Qt.alpha(Theme.accent, 0.5)
                        radius: 3
                    }
                    Repeater {
                        model: root.bars.length
                        Rectangle {
                            required property int index
                            readonly property var g: root.bars[index]
                            x: g?.x ?? 0; y: g?.y ?? 0; width: g?.w ?? 0; height: g?.h ?? 0
                            topLeftRadius: g?.tl ?? 0; topRightRadius: g?.tr ?? 0; bottomLeftRadius: g?.bl ?? 0; bottomRightRadius: g?.br ?? 0
                            color: g?.color ?? "transparent"
                            readonly property bool dim: !(g?.plain ?? true) && root.dims(g.stop)
                            opacity: (g?.op ?? 0) * light
                            property real light: dim ? 0.4 : 1
                            Behavior on light { NumberAnimation { duration: Theme.duration(120) } }
                        }
                    }
                    Repeater {
                        model: root.paths.length
                        Shape {
                            id: stroke
                            required property int index
                            readonly property var g: root.paths[index]
                            readonly property color ink: g?.color ?? "transparent"
                            anchors.fill: parent
                            opacity: g?.op ?? 0
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                readonly property bool area: stroke.g?.area ?? false
                                strokeColor: area ? (stroke.g.stacked ? root.surface : "transparent") : stroke.ink
                                strokeWidth: area ? (stroke.g.stacked ? 1.5 : -1) : stroke.g?.width ?? 2
                                strokeStyle: !area && (stroke.g?.dash?.length ?? 0) > 0 ? ShapePath.DashLine : ShapePath.SolidLine
                                dashPattern: (stroke.g?.dash?.length ?? 0) > 0 ? Array.from(stroke.g.dash).map(v => v / Math.max(0.5, stroke.g.width)) : [4, 2]
                                fillColor: area && !stroke.g.gradient ? stroke.ink : "transparent"
                                fillGradient: area && stroke.g.gradient ? wash : null
                                capStyle: strokeStyle === ShapePath.DashLine ? ShapePath.FlatCap : ShapePath.RoundCap
                                joinStyle: ShapePath.RoundJoin
                                PathSvg { path: stroke.g?.path ?? "" }
                            }
                            LinearGradient { id: wash; y1: 0; y2: stroke.height; GradientStop { position: 0; color: Qt.alpha(stroke.ink, 0.42) } GradientStop { position: 1; color: Qt.alpha(stroke.ink, 0.03) } }
                        }
                    }
                    Repeater {
                        model: root.slices.length
                        Shape {
                            id: slice
                            required property int index
                            readonly property var g: root.slices[index]
                            anchors.fill: parent
                            property real light: root.dims(g?.stop ?? -1) ? 0.45 : 1
                            opacity: (g?.op ?? 0) * light
                            Behavior on light { NumberAnimation { duration: Theme.duration(120) } }
                            preferredRendererType: Shape.CurveRenderer
                            layer.enabled: opacity < 1 // Pen and fill lie on each other
                            ShapePath { strokeWidth: (slice.g?.round ?? 0) > 0.05 ? slice.g.round * 2 : -1; strokeColor: slice.g?.color ?? "transparent"; joinStyle: ShapePath.RoundJoin; fillColor: slice.g?.color ?? "transparent"; PathSvg { path: slice.g?.path ?? "" } }
                        }
                    }
                    Repeater {
                        model: root.rules.length
                        Shape {
                            id: rule
                            required property int index
                            readonly property var g: root.rules[index]
                            anchors.fill: parent
                            opacity: g?.op ?? 0
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeColor: rule.g?.color ?? "transparent"; strokeWidth: rule.g?.width ?? 1; fillColor: "transparent"
                                strokeStyle: (rule.g?.dash?.length ?? 0) > 0 ? ShapePath.DashLine : ShapePath.SolidLine
                                dashPattern: (rule.g?.dash?.length ?? 0) > 0 ? Array.from(rule.g.dash).map(v => v / rule.g.width) : [4, 2]
                                startX: rule.g?.x0 ?? 0; startY: rule.g?.y0 ?? 0
                                PathLine { x: rule.g?.x1 ?? 0; y: rule.g?.y1 ?? 0 }
                            }
                        }
                    }
                    Loader {
                        id: cloud
                        active: root.dots.some(d => d.fast)
                        anchors.fill: parent
                        sourceComponent: Canvas { // Vectorized points: one picture instead of thousands of items
                            onAvailableChanged: requestPaint()
                            onPaint: {
                                const c = getContext("2d");
                                c.clearRect(0, 0, width, height);
                                for (const d of root.dots) {
                                    if (!d.fast) continue;
                                    c.globalAlpha = d.op * (root.dims(d.stop) ? 0.5 : 1);
                                    c.fillStyle = d.color;
                                    c.beginPath(); c.ellipse(d.x - d.size / 2, d.y - d.size / 2, d.size, d.size); c.fill();
                                }
                            }
                        }
                    }
                    Rectangle { // The rule of the selection
                        visible: root.selected !== null && (root.model.mode === "x" || root.model.mode === "y") && !root.barsOnly
                        readonly property bool across: root.model?.mode === "y"
                        x: across ? 0 : Math.round((root.selected?.at ?? 0) * root.contentW)
                        y: across ? Math.round((1 - (root.selected?.at ?? 0)) * plot.height) : 0
                        width: across ? root.contentW : 1; height: across ? 1 : plot.height
                        color: Theme.label3
                    }
                    Repeater {
                        model: root.dots.length <= 600 ? root.dots.length : 0
                        SChartSymbol {
                            required property int index
                            readonly property var g: root.dots[index]
                            visible: !(g?.fast ?? true)
                            size: Math.max(1, g?.size ?? 1)
                            x: (g?.x ?? 0) - size / 2; y: (g?.y ?? 0) - size / 2
                            symbol: g?.symbol ?? "circle"; color: g?.color ?? "transparent"; ring: root.surface
                            opacity: (g?.op ?? 0) * (root.model?.mode === "element" && root.dims(g?.stop ?? -1) ? 0.4 : 1)
                        }
                    }
                    Repeater { // Dots on the lines at the selection
                        model: root.selected && root.model.mode === "x" ? root.selected.rows.filter(r => r.el.type === "line" || r.el.type === "area") : []
                        Rectangle {
                            required property var modelData
                            readonly property var v: modelData.el.v
                            width: 10; height: 10; radius: 5
                            x: v[0] * root.contentW - 5; y: (1 - v[v.length - 1]) * plot.height - 5
                            color: { root.look; return root.colorOf(modelData.el); }
                            border.width: 2; border.color: root.surface
                        }
                    }
                    Rectangle { // Outline of the selected cell or point
                        readonly property var e: root.model?.mode === "element" ? root.selected?.el ?? null : null
                        visible: e !== null
                        readonly property bool cell: e?.type === "rectangle"
                        readonly property real s: (e?.v[2] ?? 0) + 8
                        x: !e ? 0 : cell ? e.v[0] * root.contentW : e.v[0] * root.contentW - s / 2
                        y: !e ? 0 : cell ? (1 - e.v[3]) * plot.height : (1 - e.v[1]) * plot.height - s / 2
                        width: !e ? 0 : cell ? (e.v[2] - e.v[0]) * root.contentW : s
                        height: !e ? 0 : cell ? (e.v[3] - e.v[1]) * plot.height : s
                        radius: cell ? 4 : s / 2
                        color: "transparent"; border.width: 2; border.color: Theme.label
                    }
                    Repeater {
                        model: root.notes.length
                        SText {
                            id: remark
                            required property int index
                            readonly property var g: root.notes[index]
                            x: g?.x ?? 0; y: g?.y ?? 0; text: g?.text ?? ""; color: g?.ink ?? Theme.label2; opacity: g?.op ?? 0
                            style: "caption"; emphasized: true
                            Accessible.ignored: true
                            Rectangle { z: -1; visible: remark.g?.plate ?? false; anchors.fill: parent; anchors.margins: -2; radius: 3; color: Qt.alpha(root.surface, 0.8) }
                        }
                    }
                    Item { id: overlay; anchors.fill: parent }
                }
            }
            Repeater { // Names at the ends of the lines
                model: root.nameEnds.length
                Item {
                    id: end
                    required property int index
                    readonly property var g: root.nameEnds[index]
                    opacity: g?.op ?? 0
                    readonly property bool moved: Math.abs((g?.at ?? 0) - (g?.y ?? 0)) > 2
                    Shape { // Leader
                        visible: end.moved
                        ShapePath { strokeColor: Theme.label3; strokeWidth: 1; fillColor: "transparent"; startX: (end.g?.x ?? 0) + 5; startY: end.g?.y ?? 0; PathLine { x: plot.width + 13; y: end.g?.at ?? 0 } }
                    }
                    SText { x: end.moved ? plot.width + 16 : (end.g?.x ?? 0) + 10; y: (end.g?.at ?? 0) - height / 2; text: end.g?.text ?? ""; style: "caption"; emphasized: true }
                }
            }
            Repeater {
                model: root.plain || root.yAxis.labels === false ? 0 : root.ticksY.length
                SText {
                    required property int index
                    readonly property var g: root.ticksY[index]
                    x: root.yPosition === "leading" ? -8 - width : plot.width + 8
                    y: (g?.at ?? 0) - height / 2
                    text: g?.text ?? ""; opacity: g?.op ?? 0
                    style: "caption"; level: "secondary"; font.features: ({ tnum: 1 })
                    Accessible.ignored: true
                }
            }
            Item {
                y: plot.height + 4
                x: root.scrollable ? 0 : -40
                width: plot.width + (root.scrollable ? 0 : 80); height: metrics.height + 2
                clip: root.scrollable
                visible: !root.plain && root.xAxis.labels !== false && !root.xAxis.hidden
                Repeater {
                    model: root.ticksX.length
                    SText {
                        required property int index
                        readonly property var g: root.ticksX[index]
                        x: -parent.x - (root.scrollable ? root.scrollX : 0) + (g?.beside ? (g?.at ?? 0) + 4 : M.clamp((g?.at ?? 0) - width / 2, 0, Math.max(0, root.contentW + root.sideRoom - width)))
                        text: g?.text ?? ""; opacity: g?.op ?? 0
                        style: "caption"; level: "secondary"; font.features: ({ tnum: 1 })
                        Accessible.ignored: true
                    }
                }
            }
            Repeater { // For screen readers: one element per place, in the order of the axis
                model: root.stops.length <= 120 ? root.stops : []
                Item { required property var modelData; width: 1; height: 1; Accessible.role: Accessible.StaticText; Accessible.name: root.stopText(modelData) }
            }
            SFocusRing { shown: plot.byKeyboard; targetRadius: 6 }

            MouseArea {
                id: area
                anchors.fill: parent
                anchors.margins: root.polar ? 0 : -4
                enabled: root.enabled && !root.empty
                hoverEnabled: true
                preventStealing: true
                acceptedButtons: root.selectionMode === "none" && !root.scrollable ? Qt.NoButton : Qt.LeftButton
                property real grabX: 0
                property real grabScroll: 0
                property int from: -1
                property bool dragged: false
                property var track: []
                property point rested: Qt.point(-1, -1) // Qt repeats the hover when the picture changes: a pointer at rest must not take over from the keys
                cursorShape: root.scrollable && pressed && dragged ? Qt.ClosedHandCursor : Qt.ArrowCursor
                function place(event: var): int { return root.nearest(event.x + x, event.y + y); }
                onPressed: event => {
                    plot.forceActiveFocus(Qt.MouseFocusReason);
                    plot.byKeyboard = false;
                    grabX = event.x; grabScroll = root.scrollX; dragged = false; from = place(event);
                    track = [[Date.now(), root.scrollX]];
                    coast.stop();
                    if (root.selectionMode !== "none") root.selectedIndex = from;
                }
                onPositionChanged: event => {
                    if (pressed && Math.abs(event.x - grabX) > 4) dragged = true;
                    if (pressed && root.scrollable) {
                        if (!dragged) return;
                        root.selectedIndex = -1;
                        root.scrollX = root.stretch(grabScroll - (event.x - grabX));
                        track = track.concat([[Date.now(), root.scrollX]]).slice(-6);
                        return;
                    }
                    if (root.selectionMode === "none") return;
                    if (!pressed && Math.abs(event.x - rested.x) < 1 && Math.abs(event.y - rested.y) < 1) return;
                    rested = Qt.point(event.x, event.y);
                    const i = place(event);
                    root.selectedIndex = i;
                    if (pressed && dragged && root.selectionMode === "range" && from >= 0 && i >= 0) root.range = [from, i];
                }
                onReleased: event => {
                    if (root.scrollable && dragged) {
                        const first = track[0], now = Date.now(), span = Math.max(16, now - first[0]);
                        root.land(now - track[track.length - 1][0] > 80 ? 0 : (root.scrollX - first[1]) / span * 1000);
                    } else if (!dragged && root.selectionMode === "range") root.range = null; // A click clears
                    if (!containsMouse) root.selectedIndex = -1;
                }
                onCanceled: if (root.scrollable) root.land(0)
                onExited: { rested = Qt.point(-1, -1); if (!pressed) root.selectedIndex = -1; }
                onWheel: wheel => {
                    const d = wheel.angleDelta.x !== 0 ? wheel.angleDelta.x : wheel.modifiers & Qt.ShiftModifier ? wheel.angleDelta.y : 0;
                    wheel.accepted = root.scrollable && d !== 0; // A plain wheel scrolls the page
                    if (!wheel.accepted) return;
                    coast.stop();
                    root.moveScroll(root.scrollX - d / 2);
                    rest.restart();
                }
            }
            Timer { id: rest; interval: 160; onTriggered: root.land(0) }
        }

        Rectangle { // Callout: annotation(overflowResolution: .fit(to: .chart))
            id: bubble
            readonly property bool wanted: root.callout && !root.empty && (root.selected !== null || root.rangeStops.length > 1)
            readonly property bool ranged: root.range !== null && root.rangeStops.length > 1
            readonly property var spot: root.anchorPoint(ranged)
            visible: opacity > 0
            opacity: wanted ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.duration(100) } }
            width: Math.min(info.width + 20, parent.width); height: info.height + 14
            readonly property real rightX: plot.x + spot.x + 12
            x: M.clamp(rightX + width <= root.width ? rightX : plot.x + spot.x - 12 - width, 0, Math.max(0, root.width - width))
            y: M.clamp(plot.y + spot.y - (spot.center ? height / 2 : 0), 0, Math.max(0, body.height - height))
            radius: Theme.radius.control
            color: Theme.raisedBg
            border.width: 1; border.color: Theme.controlBorder
            z: 5
            Column {
                id: info
                x: 10; y: 7
                spacing: 2
                SText { visible: text !== ""; text: bubble.ranged ? `${root.stopTitle(root.rangeStops[0])} – ${root.stopTitle(root.rangeStops[root.rangeStops.length - 1])}` : root.stopTitle(root.selected ?? bubble.lastStop); style: "caption"; level: "secondary" }
                Repeater {
                    model: bubble.ranged ? root.rangeRows() : (root.selected ?? bubble.lastStop)?.rows ?? []
                    Row {
                        id: line
                        required property var modelData
                        spacing: 6
                        Rectangle { width: 10; height: 3; radius: 1.5; anchors.verticalCenter: parent.verticalCenter; visible: line.modelData.name !== ""; color: { root.look; return line.modelData.el ? root.colorOf(line.modelData.el) : Theme.label3; } }
                        SText { text: line.modelData.sum ?? root.valueText(line.modelData); style: "callout"; emphasized: true; font.features: ({ tnum: 1 }) }
                        SText { visible: text !== "" && !root.polar; text: line.modelData.name; style: "callout"; level: "secondary" }
                    }
                }
            }
            property var lastStop: null // The text stays while the callout fades
            Connections { target: root; function onSelectedChanged(): void { if (root.selected) bubble.lastStop = root.selected; } }
        }

        Loader {
            anchors.centerIn: parent
            active: root.empty
            sourceComponent: Column { // Empty and first loading
                spacing: 6
                SSpinner { visible: root.loading; size: 22; anchors.horizontalCenter: parent.horizontalCenter }
                SIcon { visible: !root.loading; name: "bar_chart_off"; size: 34; color: Theme.label3; anchors.horizontalCenter: parent.horizontalCenter }
                SText { text: root.loading ? Theme.tr("Завантаження…") : root.emptyText; emphasized: true; level: root.loading ? "secondary" : "primary"; anchors.horizontalCenter: parent.horizontalCenter }
                SText { visible: text !== "" && !root.loading; text: root.emptyNote; style: "callout"; level: "secondary"; anchors.horizontalCenter: parent.horizontalCenter }
            }
        }
    }
    Loader {
        active: root.isTable
        anchors.fill: parent
        anchors.topMargin: header.height
        sourceComponent: SChartTable { chart: root }
    }

    // ---- Selection

    readonly property bool barsOnly: { for (const e of model?.els ?? []) if (e.type !== "bar" && e.type !== "rule" && !e.plain) return false; return true; }
    function dims(stop: int): bool {
        if (range && rangeStops.length > 1) return barsOnly && (stop < Math.min(range[0], range[1]) || stop > Math.max(range[0], range[1]));
        return selectedIndex >= 0 && stop !== selectedIndex && (barsOnly || (model?.polar ?? false) || (model?.mode === "element" && model.els[0]?.type !== "rectangle"));
    }
    function nearest(px: real, py: real): int {
        if (!model) return -1;
        const W = contentW, H = plot.height, x = px + scrollX;
        if (model.polar) {
            const dx = x - W / 2, dy = py - H / 2, r = Math.sqrt(dx * dx + dy * dy) / (Math.min(W, H) / 2), a = (Math.atan2(dx, -dy) * 180 / Math.PI + 360) % 360;
            return r > 1.05 ? -1 : stops.findIndex(s => a >= s.el.v[0] && a < s.el.v[1] && r >= s.el.v[2] - 0.1);
        }
        if (model.mode === "element") {
            let best = -1, least = 32 * 32;
            stops.forEach((s, i) => {
                const v = s.el.v, cell = s.el.type === "rectangle";
                const dx = cell ? Math.max(v[0] * W - x, 0, x - v[2] * W) : v[0] * W - x, dy = cell ? Math.max((1 - v[3]) * H - py, 0, py - (1 - v[1]) * H) : (1 - v[1]) * H - py, d = dx * dx + dy * dy;
                if (d < least) { least = d; best = i; }
            });
            return best;
        }
        const u = model.mode === "y" ? 1 - py / H : x / W;
        let best = -1, least = Infinity;
        stops.forEach((s, i) => { const d = Math.abs(s.at - u); if (d < least) { least = d; best = i; } });
        return best;
    }
    function anchorPoint(ranged: bool): var {
        const W = contentW, H = plot.height, s = ranged ? rangeStops[rangeStops.length - 1] : selected ?? bubble.lastStop;
        if (!model || !s) return { x: 0, y: 0 };
        if (model.polar) { const a = s.at * Math.PI / 180, r = Math.min(W, H) / 2 * 0.8; return { x: W / 2 + r * Math.sin(a), y: H / 2 - r * Math.cos(a), center: true }; }
        if (model.mode === "element") { const v = s.el.v; return s.el.type === "rectangle" ? { x: v[2] * W - scrollX, y: (1 - (v[1] + v[3]) / 2) * H, center: true } : { x: v[0] * W - scrollX, y: (1 - v[1]) * H, center: true }; }
        if (model.mode === "y") { let far = 0; for (const r of s.rows) far = Math.max(far, r.el.v[2] ?? r.el.v[0]); return { x: far * W + barNames * 0.8, y: (1 - s.at) * H, center: true }; }
        let wide = 0;
        for (const r of s.rows) if (r.el.type === "bar") wide = Math.min(20, r.el.v[5] * W / 2);
        return { x: s.at * W - scrollX + wide, y: 0 };
    }
    /** What a range tells: the sum for bars, the change for lines */
    function rangeRows(): var {
        const by = {};
        for (const s of rangeStops) for (const r of s.rows) if (typeof r.value === "number") (by[r.name] = by[r.name] ?? []).push(r);
        return Object.keys(by).map(name => {
            const rows = by[name], a = rows[0].value, b = rows[rows.length - 1].value, f = v => valueText({ value: v, el: rows[0].el });
            const total = rows.reduce((t, r) => t + r.value, 0);
            return { name, el: rows[0].el, sum: rows[0].el.type === "bar" ? Theme.tr("Разом %1").arg(f(total)) : `${b >= a ? "+" : ""}${f(b - a)}` + (a > 0 ? ` (${b >= a ? "+" : "\u2212"}${Math.abs(Math.round((b - a) / a * 100))} %)` : "") };
        });
    }
    function select(i: int): void {
        selectedIndex = M.clamp(i, -1, stops.length - 1);
        const s = selected;
        if (!s) return;
        if (scrollable && model.mode === "x") { // Bring it into view
            const at = s.at * contentW, edge = Math.max(20, model.X.band * contentW);
            if (at - edge / 2 < scrollX) glide(at - edge / 2); else if (at + edge / 2 > scrollX + plot.width) glide(at + edge / 2 - plot.width);
        }
        Accessible.announce(stopText(s));
    }
    function key(event: var): void {
        const k = event.key, i = selectedIndex, n = stops.length;
        if (selectionMode === "none" || !n) return;
        const side = k === Qt.Key_Left ? [-1, 0] : k === Qt.Key_Right ? [1, 0] : k === Qt.Key_Up ? [0, 1] : k === Qt.Key_Down ? [0, -1] : null;
        plot.byKeyboard = true;
        event.accepted = true;
        if (side) {
            if (model.mode === "element") return select(M.neighbor(stops, i, side[0], side[1]));
            const falls = model.polar || (model.mode === "y" && n > 1 && stops[1].at < stops[0].at), step = side[0] + (falls ? -side[1] : side[1]); // Down goes to the next row
            const next = model.polar ? (i < 0 ? 0 : (i + step + n) % n) : i < 0 ? (step > 0 ? 0 : n - 1) : M.clamp(i + step, 0, n - 1);
            if (selectionMode === "range") range = event.modifiers & Qt.ShiftModifier && i >= 0 ? [range ? range[0] : i, next] : null;
            select(next);
        } else if (k === Qt.Key_Home) select(0);
        else if (k === Qt.Key_End) select(n - 1);
        else if ((k === Qt.Key_PageUp || k === Qt.Key_PageDown) && scrollable) glide(scrollX + (k === Qt.Key_PageDown ? 1 : -1) * plot.width);
        else if (k === Qt.Key_Escape && (i >= 0 || range)) { selectedIndex = -1; range = null; }
        else event.accepted = false;
    }

    // ---- Scrolling

    property real scrollX: 0
    readonly property real scrollEnd: Math.max(0, contentW - plot.width)
    onContentWChanged: { draw(); if (!coast.running) moveScroll(scrollX); }
    function stretch(x: real): real { // Resists softly past an edge
        const soft = d => plot.width * (1 - 1 / (d * 0.55 / Math.max(1, plot.width) + 1));
        return x < 0 ? -soft(-x) : x > scrollEnd ? scrollEnd + soft(x - scrollEnd) : x;
    }
    function moveScroll(x: real): void { coast.stop(); scrollX = M.clamp(x, 0, scrollEnd); }
    function aligned(x: real): real {
        const unit = scrollSnap > 0 && model ? scrollSnap / model.X.span * contentW : 0;
        return M.clamp(unit > 0 ? Math.round(x / unit) * unit : x, 0, scrollEnd);
    }
    function land(speed: real): void { coast.go(aligned(scrollX + speed * 0.32), speed); }
    function glide(x: real): void { coast.go(aligned(x), 0); }
    function scrollTo(value: var): void { glide((model.X.to(value) - model.X.band / 2) * contentW); }
    FrameAnimation { // Goes on with the speed of the release and stops at an aligned value
        id: coast
        property real goal: 0
        property real speed: 0
        function go(x: real, v: real): void {
            goal = x; speed = v;
            if (Math.abs(root.scrollX - x) < 0.3 && Math.abs(v) < 5) { root.scrollX = x; return; }
            if (Theme.reduceMotion || !root.visible) { root.scrollX = x; return; }
            running = true;
        }
        running: false
        onTriggered: {
            const w = 2 * Math.PI / Math.max(0.05, 0.6 * Theme.springPace), dt = Math.min(0.05, frameTime) / Theme.slow, d = root.scrollX - goal, c = speed + w * d, fall = Math.exp(-w * dt);
            root.scrollX = goal + (d + c * dt) * fall;
            speed = (speed - c * w * dt) * fall;
            if (Math.abs(root.scrollX - goal) < 0.3 && Math.abs(speed) < 5) { root.scrollX = goal; stop(); }
        }
    }
}
