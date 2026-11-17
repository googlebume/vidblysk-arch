.pragma library
// Paths as lists of ["M", x, y], ["L", x, y], ["C", x1, y1, x2, y2, x, y], ["Z"]. Everything else is turned into these.

const TAU = 2 * Math.PI, D = Math.PI / 180;
function round(v) { return Math.round(v * 1000) / 1000; }
function toSvg(c) { let s = ""; for (const k of c) { s += k[0]; for (let i = 1; i < k.length; i++) s += (i > 1 ? " " : "") + round(k[i]); } return s; }

/** The commands of SwiftUI's Path. Angles are in degrees; as in SwiftUI, `clockwise` is meant for an axis that looks up */
function Path() { this.c = []; this.x = 0; this.y = 0; this.sx = 0; this.sy = 0; }
Path.prototype = {
    move(x, y) { this.c.push(["M", x, y]); this.x = this.sx = x; this.y = this.sy = y; return this; },
    addLine(x, y) { if (!this.c.length) return this.move(x, y); this.c.push(["L", x, y]); this.x = x; this.y = y; return this; },
    addLines(points) { points.forEach((p, i) => i ? this.addLine(p[0], p[1]) : this.move(p[0], p[1])); return this; },
    addCurve(x, y, x1, y1, x2, y2) { this.c.push(["C", x1, y1, x2, y2, x, y]); this.x = x; this.y = y; return this; },
    addQuadCurve(x, y, cx, cy) { return this.addCurve(x, y, this.x + (cx - this.x) * 2 / 3, this.y + (cy - this.y) * 2 / 3, x + (cx - x) * 2 / 3, y + (cy - y) * 2 / 3); },
    addRelativeArc(cx, cy, r, start, delta) { return this.ellipseArc(cx, cy, r, r, start * D, delta * D); },
    addArc(cx, cy, r, start, end, clockwise) {
        let d = (end - start) % 360;
        if (clockwise ? d > 0 : d < 0) d += clockwise ? -360 : 360;
        if (d === 0 && end !== start) d = clockwise ? -360 : 360;
        return this.addRelativeArc(cx, cy, r, start, d);
    },
    ellipseArc(cx, cy, rx, ry, a, d) {
        const x = cx + rx * Math.cos(a), y = cy + ry * Math.sin(a), n = Math.max(1, Math.ceil(Math.abs(d) / (Math.PI / 2) - 1e-9)), s = d / n, k = 4 / 3 * Math.tan(s / 4);
        if (this.c.length && this.c[this.c.length - 1][0] !== "Z") this.addLine(x, y); else this.move(x, y);
        for (let i = 0; i < n; i++) {
            const p = a + s * i, q = p + s;
            this.addCurve(cx + rx * Math.cos(q), cy + ry * Math.sin(q), cx + rx * (Math.cos(p) - k * Math.sin(p)), cy + ry * (Math.sin(p) + k * Math.cos(p)), cx + rx * (Math.cos(q) + k * Math.sin(q)), cy + ry * (Math.sin(q) - k * Math.cos(q)));
        }
        return this;
    },
    addArcTangent(x1, y1, x2, y2, r) { // addArc(tangent1End:tangent2End:radius:)
        const ax = this.x - x1, ay = this.y - y1, bx = x2 - x1, by = y2 - y1, la = Math.hypot(ax, ay), lb = Math.hypot(bx, by), turn = (ax * by - ay * bx) / (la * lb || 1);
        if (Math.abs(turn) < 1e-6) return this.addLine(x1, y1);
        const half = Math.acos(Math.max(-1, Math.min(1, (ax * bx + ay * by) / (la * lb)))) / 2, t = r / Math.tan(half), h = r / Math.sin(half);
        const mx = ax / la + bx / lb, my = ay / la + by / lb, lm = Math.hypot(mx, my), cx = x1 + mx / lm * h, cy = y1 + my / lm * h;
        const a = Math.atan2(y1 + ay / la * t - cy, x1 + ax / la * t - cx), b = Math.atan2(y1 + by / lb * t - cy, x1 + bx / lb * t - cx);
        let d = (b - a) % TAU;
        if (d > Math.PI) d -= TAU; if (d < -Math.PI) d += TAU;
        return this.ellipseArc(cx, cy, r, r, a, d);
    },
    addRect(x, y, w, h) { return this.addPath(roundedRect(w, h, [0, 0, 0, 0], false), [1, 0, 0, 1, x, y]); },
    addRoundedRect(x, y, w, h, r, style) { return this.addPath(roundedRect(w, h, [r, r, r, r], style !== "circular"), [1, 0, 0, 1, x, y]); },
    addEllipse(x, y, w, h) { return this.addPath(ellipse(w, h), [1, 0, 0, 1, x, y]); },
    addPath(c, m) { for (const k of m ? transform(c, m) : c) this.c.push(k); return this; },
    closeSubpath() { this.c.push(["Z"]); this.x = this.sx; this.y = this.sy; return this; }
};
function make(f) { const p = new Path(); f(p); return p.c; }

function ellipse(w, h) { return make(p => p.ellipseArc(w / 2, h / 2, w / 2, h / 2, -Math.PI / 2, TAU).closeSubpath()); }

// One corner in parts of the radius, measured from the corner along both edges: start, curve, line, curve, line, curve
const smooth = [1.52866483, 0, 1.08849323, 0, 0.86840689, 0, 0.66993427, 0.065496, 0.63149399, 0.074911, 0.37282392, 0.16905899, 0.16905899, 0.37282392, 0.074911, 0.63149399, 0.065496, 0.66993427, 0, 0.86840689, 0, 1.08849323, 0, 1.52866483];
const round90 = (() => { // A quarter of a circle cut in the same way, so that the two can be mixed
    const at = a => [1 - Math.sin(a), 1 - Math.cos(a)], out = [1, 0], q = Math.PI / 2, cut = [0, 18.5 * D, 20.5 * D, q - 20.5 * D, q - 18.5 * D, q];
    for (let i = 1; i < 6; i++) {
        const a = cut[i - 1], b = cut[i], k = 4 / 3 * Math.tan((b - a) / 4), p = at(a), e = at(b);
        if (i % 2) out.push(p[0] - k * Math.cos(a), p[1] + k * Math.sin(a), e[0] + k * Math.cos(b), e[1] - k * Math.sin(b));
        out.push(e[0], e[1]);
    }
    return out;
})();
/** radii: top left, top right, bottom right, bottom left. Continuous corners turn round when there is no room for them */
function roundedRect(w, h, radii, continuous) {
    const top = Math.min(w, h) / 2, r = radii.map(v => Math.max(0, v)), sums = [[r[0] + r[1], w], [r[1] + r[2], h], [r[2] + r[3], w], [r[3] + r[0], h]];
    let fit = 1;
    for (const s of sums) if (s[0] > s[1]) fit = Math.min(fit, s[1] / s[0]);
    const corners = [[0, 0, 0, -1, 1, 0], [w, 0, 1, 0, 0, 1], [w, h, 0, 1, -1, 0], [0, h, -1, 0, 0, -1]], out = []; // Position, direction in, direction out
    corners.forEach((c, i) => {
        const v = r[i] * fit;
        if (v <= 0.001) { out.push([i ? "L" : "M", c[0], c[1]]); return; }
        const t = continuous ? Math.max(0, Math.min(1, (top / v - 1) / 0.52866)) : 0, q = [];
        for (let k = 0; k < round90.length; k += 2) {
            const a = (round90[k] + (smooth[k] - round90[k]) * t) * v, b = (round90[k + 1] + (smooth[k + 1] - round90[k + 1]) * t) * v;
            q.push(c[0] - a * c[2] + b * c[4], c[1] - a * c[3] + b * c[5]);
        }
        out.push([i ? "L" : "M", q[0], q[1]], ["C"].concat(q.slice(2, 8)), ["L"].concat(q.slice(8, 10)), ["C"].concat(q.slice(10, 16)), ["L"].concat(q.slice(16, 18)), ["C"].concat(q.slice(18, 24)));
    });
    out.push(["Z"]);
    return out;
}
/** m: [a, b, c, d, tx, ty], as in CGAffineTransform */
function transform(c, m) {
    return c.map(k => { const o = [k[0]]; for (let i = 1; i < k.length; i += 2) o.push(k[i] * m[0] + k[i + 1] * m[2] + m[4], k[i] * m[1] + k[i + 1] * m[3] + m[5]); return o; });
}
function rotation(angle, cx, cy) { const s = Math.sin(angle * D), c = Math.cos(angle * D); return [c, s, -s, c, cx - cx * c + cy * s, cy - cx * s - cy * c]; }

/** Loops of points: [{ p: [[x, y]…], closed }] */
function flatten(c, steps) {
    const out = [];
    let now = null;
    for (const k of c) {
        if (k[0] === "M") { now = { p: [[k[1], k[2]]], closed: false }; out.push(now); continue; }
        if (!now) continue;
        if (now.closed) { now = { p: [now.p[0].slice()], closed: false }; out.push(now); }
        const a = now.p[now.p.length - 1];
        if (k[0] === "L") now.p.push([k[1], k[2]]);
        else if (k[0] === "Z") now.closed = true;
        else for (let i = 1, n = steps ?? 16; i <= n; i++) {
            const t = i / n, u = 1 - t, q = [u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t];
            now.p.push([a[0] * q[0] + k[1] * q[1] + k[3] * q[2] + k[5] * q[3], a[1] * q[0] + k[2] * q[1] + k[4] * q[2] + k[6] * q[3]]);
        }
    }
    for (const l of out) l.p = l.p.filter((p, i) => !i || Math.hypot(p[0] - l.p[i - 1][0], p[1] - l.p[i - 1][1]) > 1e-6);
    return out.filter(l => l.p.length > 1);
}
function ring(l) { const a = l.p[0], b = l.p[l.p.length - 1]; return l.closed && Math.hypot(a[0] - b[0], a[1] - b[1]) > 1e-6 ? l.p.concat([a]) : l.p; }
function fromLoops(loops) { const out = []; for (const l of loops) { l.p.forEach((p, i) => out.push([i ? "L" : "M", p[0], p[1]])); if (l.closed) out.push(["Z"]); } return out; }

function trim(c, from, to) {
    from = Math.max(0, Math.min(1, from)); to = Math.max(0, Math.min(1, to));
    if (from <= 0 && to >= 1) return c;
    if (to <= from) return [];
    const loops = flatten(c, 24).map(ring), len = l => l.reduce((t, p, i) => i ? t + Math.hypot(p[0] - l[i - 1][0], p[1] - l[i - 1][1]) : 0, 0);
    const total = loops.reduce((t, l) => t + len(l), 0), a = from * total, b = to * total, out = [];
    let s = 0;
    for (const l of loops) {
        let open = false;
        for (let i = 1; i < l.length; i++) {
            const p = l[i - 1], q = l[i], d = Math.hypot(q[0] - p[0], q[1] - p[1]), u = Math.max(0, (a - s) / d), v = Math.min(1, (b - s) / d);
            s += d;
            if (u >= 1 || v <= 0 || v <= u) continue;
            if (!open) { out.push(["M", p[0] + (q[0] - p[0]) * u, p[1] + (q[1] - p[1]) * u]); open = true; }
            out.push(["L", p[0] + (q[0] - p[0]) * v, p[1] + (q[1] - p[1]) * v]);
        }
    }
    return out;
}

// ---- Two shapes

function inside(loops, x, y) { // Even-odd
    let odd = false;
    for (const l of loops) for (let i = 0, n = l.p.length, j = n - 1; i < n; j = i++) {
        const a = l.p[i], b = l.p[j];
        if (a[1] > y !== b[1] > y && x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0]) odd = !odd;
    }
    return odd;
}
function area(p) { let s = 0; for (let i = 0, j = p.length - 1; i < p.length; j = i++) s += p[j][0] * p[i][1] - p[i][0] * p[j][1]; return s / 2; }
function oriented(loops) { // Outlines go one way and holes the other, so that edges link up
    return loops.map((l, i) => {
        const hole = inside(loops.filter((_, k) => k !== i), l.p[0][0] + 1e-4, l.p[0][1] + 1e-4), forward = area(l.p) > 0;
        return { p: forward === hole ? l.p.slice().reverse() : l.p, closed: true };
    });
}
function cuts(a, b) { // Edges of `a`, split where they cross `b`
    const out = [];
    for (const l of a) {
        const p = l.closed ? ring(l) : l.p;
        for (let i = 1; i < p.length; i++) {
            const s = p[i - 1], e = p[i], at = [[0, s], [1, e]];
            for (const m of b) { const q = m.closed ? ring(m) : m.p; for (let k = 1; k < q.length; k++) {
                const u = q[k - 1], v = q[k], dx = e[0] - s[0], dy = e[1] - s[1], ex = v[0] - u[0], ey = v[1] - u[1], w = dx * ey - dy * ex;
                if (Math.abs(w) < 1e-12) continue;
                const t = ((u[0] - s[0]) * ey - (u[1] - s[1]) * ex) / w, r = ((u[0] - s[0]) * dy - (u[1] - s[1]) * dx) / w;
                if (t > 1e-9 && t < 1 - 1e-9 && r >= 0 && r <= 1) at.push([t, [s[0] + dx * t, s[1] + dy * t]]);
            } }
            at.sort((x, y) => x[0] - y[0]);
            for (let k = 1; k < at.length; k++) out.push([at[k - 1][1], at[k][1]]);
        }
    }
    return out;
}
/** operation: union, intersection, subtracting, symmetricDifference, lineIntersection, lineSubtraction */
function combine(ca, cb, operation) {
    const A = flatten(ca), jitter = [1, 0, 0, 1, 0.00137, 0.00211]; // Edges that lie on each other would be ambiguous
    const B = flatten(transform(cb, jitter));
    if (operation === "lineIntersection" || operation === "lineSubtraction") {
        const want = operation === "lineIntersection", out = [];
        let last = null;
        for (const e of cuts(A, B)) {
            if (inside(B, (e[0][0] + e[1][0]) / 2, (e[0][1] + e[1][1]) / 2) !== want) { last = null; continue; }
            if (last !== e[0]) out.push(["M", e[0][0], e[0][1]]);
            out.push(["L", e[1][0], e[1][1]]);
            last = e[1];
        }
        return out;
    }
    if (operation === "symmetricDifference") return combine(ca, cb, "subtracting").concat(combine(cb, ca, "subtracting"));
    const a = oriented(A), b = oriented(B), mid = e => [(e[0][0] + e[1][0]) / 2, (e[0][1] + e[1][1]) / 2], keep = [];
    for (const e of cuts(a, b)) { const m = mid(e); if (inside(b, m[0], m[1]) === (operation === "intersection")) keep.push(e); }
    for (const e of cuts(b, a)) { const m = mid(e); if (inside(a, m[0], m[1]) === (operation !== "union")) keep.push(operation === "subtracting" ? [e[1], e[0]] : e); }
    const key = p => Math.round(p[0] * 200) + "," + Math.round(p[1] * 200), from = {}, loops = [];
    keep.forEach((e, i) => (from[key(e[0])] = from[key(e[0])] ?? []).push(i));
    const used = keep.map(() => false);
    for (let i = 0; i < keep.length; i++) {
        if (used[i]) continue;
        const p = [], first = key(keep[i][0]);
        for (let k = i; k !== undefined; ) {
            used[k] = true;
            p.push(keep[k][0]);
            const end = key(keep[k][1]);
            k = end === first ? undefined : (from[end] ?? []).find(n => !used[n]);
        }
        if (p.length > 2) loops.push({ p, closed: true });
    }
    return fromLoops(loops);
}

// ---- Morph

function resample(c, n) { // n points at even distances along the longest loop
    const loops = flatten(c).map(ring), len = l => l.reduce((t, p, i) => i ? t + Math.hypot(p[0] - l[i - 1][0], p[1] - l[i - 1][1]) : 0, 0);
    if (!loops.length) return [];
    let l = loops.reduce((a, b) => len(b) > len(a) ? b : a), out = [], s = 0, i = 1;
    if (area(l) < 0) l = l.slice().reverse();
    const total = len(l);
    for (let k = 0; k < n; k++) {
        const want = total * k / n;
        for (;;) {
            const d = Math.hypot(l[i][0] - l[i - 1][0], l[i][1] - l[i - 1][1]);
            if (s + d >= want || i === l.length - 1) { const t = d ? (want - s) / d : 0; out.push([l[i - 1][0] + (l[i][0] - l[i - 1][0]) * t, l[i - 1][1] + (l[i][1] - l[i - 1][1]) * t]); break; }
            s += d; i++;
        }
    }
    return out;
}
function pair(ca, cb, n) { // Starts of both outlines are matched, so nothing twists on the way
    const a = resample(ca, n), b = resample(cb, n);
    if (!a.length || !b.length) return [a, a];
    let best = 0, least = Infinity;
    for (let s = 0; s < n; s++) { let d = 0; for (let i = 0; i < n; i += 4) { const q = b[(i + s) % n]; d += (a[i][0] - q[0]) ** 2 + (a[i][1] - q[1]) ** 2; } if (d < least) { least = d; best = s; } }
    return [a, b.map((_, i) => b[(i + best) % n])];
}
function between(p, t) { return p[0].map((a, i) => [i ? "L" : "M", a[0] + (p[1][i][0] - a[0]) * t, a[1] + (p[1][i][1] - a[1]) * t]).concat([["Z"]]); }
function star(w, h, points, depth) {
    return Array.from({ length: points * 2 }, (_, i) => { const a = i * Math.PI / points, r = i % 2 ? depth : 1; return [i ? "L" : "M", w / 2 + Math.sin(a) * r * w / 2, h / 2 - Math.cos(a) * r * h / 2]; }).concat([["Z"]]);
}
