.pragma library
// Data to geometry for SChart. Everything is in units of the plot, 0..1 from the bottom left, so a resize never animates.

function isDate(v) { return Object.prototype.toString.call(v) === "[object Date]"; }
function num(v) { return typeof v === "number" ? v : isDate(v) ? v.getTime() : NaN; }
function keyOf(v) { return isDate(v) ? String(v.getTime()) : String(v); }
function clamp(v, a, b) { return Math.max(a, Math.min(b, v)); }

// ---- Scales

const forward = {
    linear: v => v, date: v => v,
    log: v => v > 0 ? Math.log(v) / Math.LN10 : NaN,
    squareRoot: v => v < 0 ? -Math.sqrt(-v) : Math.sqrt(v),
    symmetricLog: v => (v < 0 ? -1 : 1) * Math.log(1 + Math.abs(v)) / Math.LN10
};
const backward = {
    linear: v => v, date: v => v, log: v => Math.pow(10, v), squareRoot: v => (v < 0 ? -1 : 1) * v * v,
    symmetricLog: v => (v < 0 ? -1 : 1) * (Math.pow(10, Math.abs(v)) - 1)
};
function niceStep(span, count) {
    const raw = span / Math.max(1, count), p = Math.pow(10, Math.floor(Math.log(raw) / Math.LN10 + 1e-9)), k = raw / p;
    return (k <= 1 ? 1 : k <= 2 ? 2 : k <= 2.5 ? 2.5 : k <= 5 ? 5 : 10) * p;
}
function linearTicks(lo, hi, count) {
    const step = niceStep(hi - lo, count), out = [];
    for (let i = Math.ceil(lo / step - 1e-9); i * step <= hi + step * 1e-9; i++) out.push(Number((i * step).toPrecision(12)));
    return out;
}
function logTicks(lo, hi, count) {
    const a = Math.floor(Math.log(lo) / Math.LN10 + 1e-9), b = Math.ceil(Math.log(hi) / Math.LN10 - 1e-9), out = [];
    const each = Math.max(1, Math.ceil((b - a) / count)), fine = b - a <= 2 ? [1, 2, 5] : [1];
    for (let e = a; e <= b; e += each) for (const m of fine) { const v = m * Math.pow(10, e); if (v >= lo * 0.999 && v <= hi * 1.001) out.push(Number(v.toPrecision(12))); }
    return out;
}
const HOUR = 3600e3, DAY = 24 * HOUR;
const calendar = [["hour", 1, HOUR], ["hour", 3, 3 * HOUR], ["hour", 6, 6 * HOUR], ["hour", 12, 12 * HOUR], ["day", 1, DAY], ["day", 2, 2 * DAY], ["week", 1, 7 * DAY],
    ["week", 2, 14 * DAY], ["month", 1, 30.4 * DAY], ["month", 3, 91 * DAY], ["month", 6, 182 * DAY], ["year", 1, 365 * DAY], ["year", 5, 1826 * DAY], ["year", 10, 3652 * DAY]];
function dateTicks(lo, hi, count) {
    const c = calendar.find(s => (hi - lo) / s[2] <= count + 0.5) ?? calendar[calendar.length - 1], unit = c[0], n = c[1], d = new Date(lo), out = [];
    d.setMinutes(0, 0, 0);
    if (unit === "hour") d.setHours(Math.floor(d.getHours() / n) * n); else d.setHours(0);
    if (unit === "week") d.setDate(d.getDate() - (d.getDay() + 6) % 7); // Monday
    if (unit === "month") d.setMonth(Math.floor(d.getMonth() / n) * n, 1);
    if (unit === "year") d.setFullYear(Math.floor(d.getFullYear() / n) * n, 0, 1);
    for (let i = 0; i < 400 && d.getTime() <= hi; i++) {
        if (d.getTime() >= lo) out.push(d.getTime());
        if (unit === "hour") d.setHours(d.getHours() + n);
        else if (unit === "day") d.setDate(d.getDate() + n);
        else if (unit === "week") d.setDate(d.getDate() + 7 * n);
        else if (unit === "month") d.setMonth(d.getMonth() + n);
        else d.setFullYear(d.getFullYear() + n);
    }
    return { values: out, unit: unit === "week" ? "day" : unit };
}
/** o: { type, domain, zero, pad (data units), nice, reversed, count, values } */
function scale(values, o) {
    const first = values.find(v => v !== undefined && v !== null);
    const type = o.type && o.type !== "automatic" ? o.type : typeof first === "string" ? "category" : isDate(first) ? "date" : "linear";
    const flip = u => o.reversed ? 1 - u : u;
    if (type === "category") {
        const cats = [], seen = {};
        for (const v of o.domain ?? values) { const k = keyOf(v); if (v !== undefined && v !== null && !seen[k]) { seen[k] = 1; cats.push(k); } }
        const at = {}, n = Math.max(1, cats.length);
        cats.forEach((c, i) => at[c] = i);
        return { type, cats, band: 1 / n, lo: 0, hi: n, span: n, ticks: o.values ? o.values.map(keyOf) : cats, unit: "",
            to: v => { const i = at[keyOf(v)]; return i === undefined ? NaN : flip((i + 0.5) / n); },
            from: u => cats[clamp(Math.floor(flip(u) * n), 0, n - 1)] };
    }
    const f = forward[type] ?? forward.linear, g = backward[type] ?? backward.linear;
    let lo = Infinity, hi = -Infinity;
    if (o.domain) { lo = num(o.domain[0]); hi = num(o.domain[1]); }
    else {
        for (const v of values) { const x = num(v); if (isFinite(x) && isFinite(f(x))) { lo = Math.min(lo, x); hi = Math.max(hi, x); } }
        if (!isFinite(lo)) { lo = 0; hi = 1; }
        lo -= o.pad ?? 0; hi += o.pad ?? 0;
        if (o.zero && type !== "log" && type !== "date") { lo = Math.min(0, lo); hi = Math.max(0, hi); }
        if (lo === hi) { if (type === "log") hi = lo * 10; else { lo -= lo === 0 ? 0 : 1; hi += 1; } }
        if (o.nice && type === "log") { lo = Math.pow(10, Math.floor(Math.log(lo) / Math.LN10 + 1e-9)); hi = Math.pow(10, Math.ceil(Math.log(hi) / Math.LN10 - 1e-9)); }
        else if (o.nice && type !== "date") { const s = niceStep(hi - lo, o.count ?? 5); lo = Math.floor(lo / s + 1e-9) * s; hi = Math.ceil(hi / s - 1e-9) * s; }
    }
    const a = f(lo), b = f(hi), many = o.count ?? 5;
    const auto = type === "date" ? dateTicks(lo, hi, many) : { values: type === "log" ? logTicks(lo, hi, many) : linearTicks(lo, hi, many), unit: "" };
    return { type, cats: null, band: 0, lo, hi, span: hi - lo, unit: auto.unit, ticks: o.values ? o.values.map(num) : auto.values,
        to: v => flip((f(num(v)) - a) / (b - a)), from: u => g(a + (b - a) * flip(u)) };
}

// ---- Bins

/** NumberBins: [{ start, end, count }] with round edges */
function numberBins(values, count) {
    let lo = Infinity, hi = -Infinity;
    for (const v of values) { lo = Math.min(lo, v); hi = Math.max(hi, v); }
    if (!isFinite(lo)) return [];
    const step = niceStep(Math.max(hi - lo, 1e-9), count), first = Math.floor(lo / step + 1e-9), n = Math.max(1, Math.floor(hi / step + 1e-9) - first + 1);
    const out = Array.from({ length: n }, (_, i) => ({ start: Number(((first + i) * step).toPrecision(12)), end: Number(((first + i + 1) * step).toPrecision(12)), count: 0 }));
    for (const v of values) out[clamp(Math.floor(v / step + 1e-9) - first, 0, n - 1)].count++;
    return out;
}
/** DateBins(unit): the start of the hour, day, week, month or year of every date, counted */
function dateBins(dates, unit) {
    const groups = {};
    for (const source of dates) {
        const d = new Date(source.getTime());
        d.setMinutes(0, 0, 0);
        if (unit !== "hour") d.setHours(0);
        if (unit === "week") d.setDate(d.getDate() - (d.getDay() + 6) % 7);
        if (unit === "month" || unit === "year") d.setDate(1);
        if (unit === "year") d.setMonth(0);
        const k = d.getTime();
        groups[k] = groups[k] ?? { start: d, count: 0 };
        groups[k].count++;
    }
    return Object.keys(groups).map(Number).sort((a, b) => a - b).map(k => groups[k]);
}

// ---- Lines

function fix(v) { return Math.round(v * 100) / 100; }
function pt(p) { return `${fix(p[0])} ${fix(p[1])}`; }
/** Path through the points, without the leading move */
function curve(p, kind, tension) {
    let s = "";
    const n = p.length;
    if (n < 2) return s;
    if (kind === "stepStart" || kind === "stepEnd" || kind === "stepCenter") {
        for (let i = 1; i < n; i++) {
            const a = p[i - 1], b = p[i], x = kind === "stepStart" ? a[0] : kind === "stepEnd" ? b[0] : (a[0] + b[0]) / 2;
            s += `L${fix(x)} ${fix(a[1])}L${fix(x)} ${fix(b[1])}L${pt(b)}`;
        }
        return s;
    }
    if (kind === "monotone" && n > 2) { // Fritsch-Carlson: never goes past the data
        const d = [], m = [];
        for (let i = 0; i < n - 1; i++) d.push((p[i + 1][1] - p[i][1]) / ((p[i + 1][0] - p[i][0]) || 1e-6));
        m.push(d[0]);
        for (let i = 1; i < n - 1; i++) m.push(d[i - 1] * d[i] <= 0 ? 0 : 2 * d[i - 1] * d[i] / (d[i - 1] + d[i]));
        m.push(d[n - 2]);
        for (let i = 0; i < n - 1; i++) {
            if (d[i] === 0) { m[i] = m[i + 1] = 0; continue; }
            const a = m[i] / d[i], b = m[i + 1] / d[i], h = Math.sqrt(a * a + b * b);
            if (h > 3) { m[i] = 3 * a / h * d[i]; m[i + 1] = 3 * b / h * d[i]; }
        }
        for (let i = 0; i < n - 1; i++) {
            const h = (p[i + 1][0] - p[i][0]) / 3;
            s += `C${fix(p[i][0] + h)} ${fix(p[i][1] + m[i] * h)} ${fix(p[i + 1][0] - h)} ${fix(p[i + 1][1] - m[i + 1] * h)} ${pt(p[i + 1])}`;
        }
        return s;
    }
    if ((kind === "catmullRom" || kind === "cardinal") && n > 2) {
        const k = (1 - (kind === "cardinal" ? tension : 0)) / 6;
        for (let i = 0; i < n - 1; i++) {
            const a = p[Math.max(0, i - 1)], b = p[i], c = p[i + 1], e = p[Math.min(n - 1, i + 2)];
            s += `C${fix(b[0] + (c[0] - a[0]) * k)} ${fix(b[1] + (c[1] - a[1]) * k)} ${fix(c[0] - (e[0] - b[0]) * k)} ${fix(c[1] - (e[1] - b[1]) * k)} ${pt(c)}`;
        }
        return s;
    }
    for (let i = 1; i < n; i++) s += "L" + pt(p[i]);
    return s;
}
function linePath(p, kind, tension) { return p.length ? "M" + pt(p[0]) + (p.length > 1 ? curve(p, kind, tension) : `L${fix(p[0][0] + 0.01)} ${fix(p[0][1])}`) : ""; }
function areaPath(top, bottom, kind, tension) {
    if (top.length < 2) return "";
    const back = bottom.slice().reverse(), mirrored = kind === "stepStart" ? "stepEnd" : kind === "stepEnd" ? "stepStart" : kind;
    return "M" + pt(top[0]) + curve(top, kind, tension) + "L" + pt(back[0]) + curve(back, mirrored, tension) + "Z";
}
/** Slice of a pie, degrees clockwise from the top. `inset` keeps the edges parallel to those of the neighbors */
function sectorPath(cx, cy, r0, r1, a0, a1, inset) {
    const D = Math.PI / 180, half = (a1 - a0) / 2 * D;
    if (r1 <= 0 || half <= 0) return "";
    const whole = a1 - a0 >= 359.99, e = whole ? 0 : Math.min(half * 0.98, Math.asin(Math.min(1, inset / r1)));
    const at = (r, a) => [cx + r * Math.sin(a), cy - r * Math.cos(a)], from = a0 * D + e, to = whole ? from + 2 * Math.PI - 0.0001 : a1 * D - e;
    let s = `M${pt(at(r1, from))}A${fix(r1)} ${fix(r1)} 0 ${to - from > Math.PI ? 1 : 0} 1 ${pt(at(r1, to))}`;
    const i = r0 > 0 ? Math.asin(Math.min(1, inset / r0)) : Math.PI;
    if (whole) return r0 > 0 ? s + `L${pt(at(r0, to))}A${fix(r0)} ${fix(r0)} 0 1 0 ${pt(at(r0, from))}Z` : s + "Z";
    if (i < half) return s + `L${pt(at(r0, a1 * D - i))}A${fix(r0)} ${fix(r0)} 0 ${a1 * D - a0 * D - 2 * i > Math.PI ? 1 : 0} 0 ${pt(at(r0, a0 * D + i))}Z`;
    return s + `L${pt(at(Math.min(r1 * 0.98, inset / Math.max(half > Math.PI / 2 ? 0.25 : 0.001, Math.sin(half))), a0 * D + half))}Z`;
}

// ---- Marks to elements

function read(d, i, k) { return typeof k === "function" ? k(d, i) : k === undefined || k === null || k === "" ? undefined : d[k]; }
function given(v) { return v !== undefined && v !== null && v !== ""; }

/**
 * marks: objects with the properties of SChartMark. o: { x, y: options of the axes }.
 * Elements have a stable `key` and a vector `v` of numbers that SChart moves with springs.
 */
function build(marks, o) {
    const rows = [], series = [], known = {};
    const addSeries = n => { if (!known[n]) { known[n] = 1; series.push(n); } };
    let zeroX = false, zeroY = false, polar = false, normalized = false;
    marks.forEach((m, s) => {
        if (m.hidden || m.plotted) return;
        if (!m.data) { // Constants: a rule, a band
            rows.push({ s, i: 0, d: null, x: m.x, y: m.y, xs: m.xStart, xe: m.xEnd, ys: m.yStart, ye: m.yEnd, name: "", gap: false });
            return;
        }
        const list = m.data;
        for (let i = 0; i < list.length; i++) {
            const d = list[i], by = read(d, i, m.foregroundStyleBy), name = given(by) ? String(by) : m.series;
            const r = { s, i, d, name, x: read(d, i, m.x), y: read(d, i, m.y), xs: read(d, i, m.xStart), xe: read(d, i, m.xEnd), ys: read(d, i, m.yStart), ye: read(d, i, m.yEnd) };
            if (name !== "") addSeries(name);
            if (m.type === "sector") { polar = true; r.value = Math.max(0, num(read(d, i, m.angle)) || 0); r.x = undefined; r.y = undefined; }
            rows.push(r);
        }
    });

    // Which axis carries the values
    const horizontal = {};
    marks.forEach((m, s) => {
        const r = rows.find(q => q.s === s);
        if (r) horizontal[s] = m.type === "bar" && (typeof r.y === "string" || o.y.type === "category" || (given(r.xs) && given(r.y) && !given(r.x) && typeof r.y !== "number"));
    });

    // Stacks, in data units
    const sums = {}, up = {}, down = {}, groups = {};
    for (const r of rows) {
        const m = marks[r.s], h = horizontal[r.s];
        if (m.type !== "bar" && m.type !== "area") continue;
        r.base = h ? r.y : r.x;
        if (!h && m.type === "bar" && given(r.xs) && given(r.xe) && !given(r.x)) { zeroY = true; r.binned = true; r.v0 = given(r.ys) ? num(r.ys) : 0; r.v1 = given(r.ye) ? num(r.ye) : num(r.y); r.value = r.v1; r.gap = isNaN(r.v1); continue; }
        r.value = num(h ? r.x : r.y);
        const from = h ? r.xs : r.ys, to = h ? r.xe : r.ye;
        if (given(from) && given(to)) { r.v0 = num(from); r.v1 = num(to); r.ranged = true; r.value = r.v1; continue; }
        if (h) zeroX = true; else zeroY = true;
        r.gap = isNaN(r.value);
        r.v0 = 0; r.v1 = r.value;
        if (m.stacking === "unstacked" || m.stacking === "grouped") {
            if (m.stacking === "grouped") { (groups[r.s] = groups[r.s] ?? []); if (groups[r.s].indexOf(r.name) < 0) groups[r.s].push(r.name); }
            continue;
        }
        if (r.gap) continue;
        const k = r.s + "|" + keyOf(r.base);
        sums[k] = (sums[k] ?? 0) + Math.abs(r.value);
        const side = r.value < 0 ? down : up;
        r.v0 = side[k] ?? 0; r.v1 = side[k] = r.v0 + r.value;
        r.stack = k;
        r.stacked = true;
    }
    const last = {};
    for (const r of rows) if (r.stacked) {
        const m = marks[r.s], t = sums[r.stack] || 1;
        if (m.stacking === "normalized") { r.v0 /= t; r.v1 /= t; normalized = true; }
        if (m.stacking === "center") { r.v0 -= t / 2; r.v1 -= t / 2; }
        if (r.v1 !== r.v0) last[r.stack + (r.value < 0 ? "-" : "+")] = r;
    }

    // Domains
    const xv = [], yv = [], spots = { x: [], y: [] }, ranged = { x: false, y: false };
    for (const r of rows) {
        const m = marks[r.s], h = horizontal[r.s];
        if (m.type === "sector") continue;
        for (const v of [r.xs, r.xe]) if (given(v)) xv.push(v);
        for (const v of [r.ys, r.ye]) if (given(v)) yv.push(v);
        if (m.type === "bar" || m.type === "area") {
            const own = h ? xv : yv, base = h ? yv : xv, axis = h ? "y" : "x";
            if (!r.gap && !r.ranged) own.push(r.v0, r.v1);
            if (given(r.base)) base.push(r.base);
            if (m.type === "bar" && given(r.base) && typeof r.base !== "string") spots[axis].push(num(r.base));
        } else {
            if (given(r.x)) xv.push(r.x);
            if (given(r.y)) yv.push(r.y);
        }
    }
    const spacing = list => { // The narrowest step between bars on an axis of numbers or dates
        const s = Array.from(new Set(list)).sort((a, b) => a - b);
        let d = Infinity;
        for (let i = 1; i < s.length; i++) d = Math.min(d, s[i] - s[i - 1]);
        return isFinite(d) ? d : s.length ? DAY : 0;
    };
    const stepX = spacing(spots.x), stepY = spacing(spots.y);
    const plots = marks.filter(m => m.plotted && !m.hidden);
    if (plots.length && !xv.length && !o.x.domain) xv.push(plots[0].domain[0], plots[0].domain[1]);
    const X = scale(xv, Object.assign({ zero: zeroX, nice: zeroX || !xv.some(isDate) && plots.length === 0, pad: stepX / 2 }, o.x, normalized && zeroX ? { domain: o.x.domain ?? [0, 1] } : {}));
    const curves = [];
    marks.forEach((m, s) => {
        if (!m.plotted || m.hidden) return;
        const a = Math.max(num(m.domain?.[0] ?? X.lo), X.lo), b = Math.min(num(m.domain?.[1] ?? X.hi), X.hi), n = m.samples, name = m.series, list = [];
        if (name !== "") addSeries(name);
        for (let i = 0; i <= n; i++) {
            const x = X.type === "log" ? a * Math.pow(b / a, i / n) : a + (b - a) * i / n, out = m.plotted(x), pair = Array.isArray(out);
            const y1 = pair ? out[1] : out, y0 = pair ? out[0] : 0;
            list.push({ s, i, d: null, name, x, y: y1, v0: y0, v1: y1, value: y1, base: x, gap: !isFinite(y1) || !isFinite(y0), plotted: true, ranged: pair });
            if (isFinite(y1)) yv.push(y1);
        }
        if (m.type === "area") zeroY = true;
        curves.push(...list);
    });
    rows.push(...curves);
    const Y = scale(yv, Object.assign({ zero: zeroY, nice: true, pad: stepY / 2 }, o.y, o.y.type === "category" || yv.length && typeof yv[0] === "string" ? { reversed: !o.y.reversed } : {}, normalized && zeroY ? { domain: o.y.domain ?? [0, 1] } : {}));
    const base = S => { const u = S.to(0); return isFinite(u) ? clamp(u, 0, 1) : S.type === "log" ? 0 : clamp(u || 0, 0, 1); };
    const floor = (S, v) => { const u = S.to(v); return isFinite(u) ? u : S.type === "log" ? 0 : NaN; };

    // Elements
    const els = [];
    const totals = {}, run = {};
    for (const r of rows) if (marks[r.s].type === "sector") totals[r.s] = (totals[r.s] ?? 0) + r.value;
    let lo = Infinity, hi = -Infinity;
    for (const r of rows) { const m = marks[r.s]; if (m.colorValue && r.d) { r.heat = num(read(r.d, r.i, m.colorValue)); if (isFinite(r.heat)) { lo = Math.min(lo, r.heat); hi = Math.max(hi, r.heat); } } }
    const widest = {};
    for (const r of rows) {
        const m = marks[r.s], h = horizontal[r.s];
        const e = { mark: r.s, type: m.type, name: r.name, d: r.d, row: r, key: "", v: null, heat: isFinite(r.heat) ? (hi > lo ? (r.heat - lo) / (hi - lo) : 1) : -1, value: r.value, base: r.base, stop: -1, horizontal: !!h };
        const id = given(m.key) && r.d ? String(read(r.d, r.i, m.key)) : null;
        if (m.type === "sector") {
            const total = totals[r.s] || 1, a = run[r.s] ?? 0, b = a + r.value / total * 360;
            run[r.s] = b;
            e.share = r.value / total; e.value = r.value; e.base = r.name; e.from = a;
            e.v = [a, b, m.innerRadius, m.outerRadius]; e.key = id ?? r.name ?? r.i;
        } else if (m.type === "bar") {
            const B = h ? Y : X, V = h ? X : Y, g = groups[r.s], n = g ? g.length : 1, slot = g ? g.indexOf(r.name) : 0;
            const binned = !!r.binned;
            const c = binned ? (B.to(r.xs) + B.to(r.xe)) / 2 : B.to(r.base), band = binned ? Math.abs(B.to(r.xe) - B.to(r.xs)) : B.band || Math.abs(B.to(B.lo + (h ? stepY : stepX)) - B.to(B.lo));
            if (binned) { e.base = r.xs; e.binned = true; }
            if (r.gap || !isFinite(c)) continue;
            // Center, both ends, place in the group, size of the group, band
            e.v = [c, floor(V, r.v0), V.to(r.v1), slot - (n - 1) / 2, n, band];
            e.cap = r.ranged ? "both" : !r.stacked || last[r.stack + (r.value < 0 ? "-" : "+")] === r ? "end" : "none";
            e.touching = r.stacked && r.v0 !== 0 && m.stacking !== "center";
            e.key = id ?? r.name + "|" + keyOf(e.base) + (r.ranged ? "|" + r.i : "");
            if (r.ranged) e.text = [r.v0, r.v1];
        } else if (m.type === "area") {
            e.v = [X.to(r.base), floor(Y, r.v0), Y.to(r.v1)]; e.key = r.name + "|" + (r.plotted ? r.i : keyOf(r.base));
            e.gap = r.gap || !isFinite(e.v[2]) || !isFinite(e.v[1]); e.group = r.s + "|" + r.name; e.stacked = !!r.stacked;
            if (r.ranged) e.text = [r.v0, r.v1];
        } else if (m.type === "line") {
            const y = r.plotted ? r.v1 : num(r.y);
            e.base = r.x; e.value = y; e.v = [X.to(r.x), Y.to(y)]; e.key = r.name + "|" + (r.plotted ? r.i : id ?? keyOf(r.x)); e.gap = !isFinite(e.v[1]) || !isFinite(e.v[0]); e.group = r.s + "|" + r.name;
        } else if (m.type === "point") {
            let size = given(m.symbolSizeBy) && r.d ? num(read(r.d, r.i, m.symbolSizeBy)) : NaN;
            if (isFinite(size)) widest[r.s] = Math.max(widest[r.s] ?? 0, size); else size = -1;
            e.base = r.x; e.value = typeof r.y === "string" ? r.y : num(r.y); e.v = [X.to(r.x), Y.to(r.y), size]; e.key = id ?? r.name + "|" + r.i;
            if (!isFinite(e.v[0]) || !isFinite(e.v[1])) continue;
        } else if (m.type === "rectangle") {
            const side = (S, v, a, b) => given(a) && given(b) ? [S.to(a), S.to(b)] : given(v) ? [S.to(v) - (S.band || 0.02) / 2, S.to(v) + (S.band || 0.02) / 2] : [0, 1];
            const p = side(X, r.x, r.xs, r.xe), q = side(Y, r.y, r.ys, r.ye);
            e.base = r.x; e.value = isFinite(r.heat) ? r.heat : r.y; e.v = [Math.min(p[0], p[1]), Math.min(q[0], q[1]), Math.max(p[0], p[1]), Math.max(q[0], q[1])];
            e.key = id ?? (r.d ? keyOf(r.x ?? r.xs) + "|" + keyOf(r.y ?? r.ys) : "band"); e.plain = !r.d;
        } else if (m.type === "rule") {
            const x = given(r.x), y = given(r.y);
            e.v = [x ? X.to(r.x) : given(r.xs) ? X.to(r.xs) : 0, y ? Y.to(r.y) : given(r.ys) ? Y.to(r.ys) : 0, x ? X.to(r.x) : given(r.xe) ? X.to(r.xe) : 1, y ? Y.to(r.y) : given(r.ye) ? Y.to(r.ye) : 1];
            e.key = id ?? "rule" + r.i; e.value = r.y ?? r.x; e.base = r.x;
            if (!e.v.every(isFinite)) continue;
        }
        e.key = r.s + ":" + m.type + ":" + e.key;
        els.push(e);
    }
    for (const e of els) if (e.type === "point") e.v[2] = e.v[2] < 0 ? marks[e.mark].symbolSize : Math.sqrt(e.v[2] / widest[e.mark]) * marks[e.mark].symbolSize; // The area shows the value

    // Stops: what hover and the arrow keys walk over
    const kinds = marks.filter(m => !m.hidden).map(m => m.type), stops = [];
    const mode = polar ? "angle" : kinds.some(k => k === "rectangle" && marks.some(m => m.type === "rectangle" && m.data)) || kinds.every(k => k === "point" || k === "rule") && kinds.indexOf("point") >= 0 ? "element"
        : Object.values(horizontal).some(v => v) ? "y" : "x";
    const S = mode === "y" ? Y : X, found = {};
    for (const e of els) {
        if (e.type === "rule" || e.plain || e.gap) continue;
        const item = { name: e.name, value: e.value, text: e.text, el: e, share: e.share };
        if (mode === "angle" || mode === "element") {
            if (mode === "element" && e.type !== "rectangle" && e.type !== "point") continue;
            e.stop = stops.length;
            stops.push({ at: mode === "angle" ? (e.v[0] + e.v[1]) / 2 : 0, value: e.base, y: e.row.y, rows: [item], el: e });
        } else {
            if (e.row.plotted && e.row.i % Math.max(1, Math.round(marks[e.mark].samples / 40))) continue; // A curve is read at 40 places
            const k = keyOf(e.base);
            if (!found[k]) stops.push(found[k] = { at: e.v[0], value: e.base, end: e.binned ? e.row.xe : undefined, rows: [] });
            const same = found[k].rows.find(q => q.name === item.name && q.value === item.value && !q.text && !item.text);
            if (!same) found[k].rows.push(item); // Points drawn on a line are the same number
        }
    }
    if (mode === "x" || mode === "y") {
        if (S.type === "category" && mode === "y") stops.reverse();
        stops.sort((a, b) => a.at - b.at);
        if (S.type === "category" && mode === "y") stops.reverse(); // From the top row down
        const at = {};
        stops.forEach((q, i) => at[keyOf(q.value)] = i);
        for (const e of els) if (e.base !== undefined && at[keyOf(e.base)] !== undefined && e.type !== "rule") e.stop = at[keyOf(e.base)];
    }
    return { els, X, Y, series, stops, mode, normalized, polar, baseX: base(X), baseY: base(Y), heat: hi >= lo ? [lo, hi] : null };
}

/** The next element in a direction, for the arrow keys on a scatter plot or a heat map */
function neighbor(stops, from, dx, dy) {
    const mid = e => e.type === "rectangle" ? [(e.v[0] + e.v[2]) / 2, (e.v[1] + e.v[3]) / 2] : [e.v[0], e.v[1]];
    if (from < 0) return stops.length ? 0 : -1;
    const a = mid(stops[from].el);
    let best = from, least = Infinity;
    stops.forEach((s, i) => {
        const b = mid(s.el), along = (b[0] - a[0]) * dx + (b[1] - a[1]) * dy, across = Math.abs((b[0] - a[0]) * dy) + Math.abs((b[1] - a[1]) * dx);
        if (i !== from && along > 1e-6 && along + across * 2.5 < least) { least = along + across * 2.5; best = i; }
    });
    return best;
}
