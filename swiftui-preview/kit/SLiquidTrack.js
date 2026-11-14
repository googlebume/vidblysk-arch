.pragma library
// Movement of the liquid for SLiquidTrack.qml: springs with real speed, in px and seconds. Nothing here is a clip:
// every value can get a new goal at any moment and goes on from where it is.

function value(x) { return { x: x, v: 0 }; }
function chase(o, goal, stiffness, damping, dt) { o.v += ((goal - o.x) * stiffness - o.v * damping) * dt; o.x += o.v * dt; }
function pull(o, goal, stiffness, damping, dt) { const t = tuned(stiffness, damping); chase(o, goal, t.k, t.c, dt); } // `chase` is for what follows the finger: never slower

// Taste of the user: Theme.springPace and springBounce. Read once a frame by feel(), then tuned() is cheap
let taste = { pace: 1, bounce: 1, damping: null }, known = {};
function feel(pace, bounce, damping) { if (pace !== taste.pace || bounce !== taste.bounce) known = {}; taste = { pace: pace, bounce: bounce, damping: damping }; }
function tuned(k, c) { // As SSpring does it with `response`, which is 2π / √k and not less than 0.1 s
    if (taste.pace === 1 && taste.bounce === 1) return { k: k, c: c };
    const key = k + "/" + c;
    if (known[key]) return known[key];
    const w = Math.sqrt(k), fast = Math.min(w / taste.pace, Math.max(w, 20 * Math.PI));
    return known[key] = { k: fast * fast, c: 2 * taste.damping(c / (2 * w)) * fast };
}
function kick(o, speed) { o.v += speed / Math.max(0.3, taste.pace); } // As far as before, whatever the pace

function clamp(x, a, b) { return Math.max(a, Math.min(b, x)); }
function smooth(t) { t = clamp(t, 0, 1); return t * t * (3 - 2 * t); }

function create() {
    return {
        lead: value(0), hx: value(0), hy: value(0), lag: value(0), lastTarget: 0, speed: 0,
        front: value(0), wide: value(0), anchor: 0, side: 1, // The pool: from `anchor` to `front`, `side` is where it grows
        horn0: value(0), horn1: value(0), waist: 0, torn: 1, joined: true, start: 0, end: 0, r0: 0, r1: 0, gap: 0,
        bulge: value(0), energy: 0, time: 0, glint: 2, shone: false, mingle: value(0), clear: value(0),
        far: value(0), near: 0, fresh: false, // Of a picker: the end of the old plate the drop leaves last, and the one it goes over
        running: false, goal: 0, // The drop that goes ahead of the pool
        A: { x: value(0), hx: value(0), hy: value(0), y: value(0) }, B: { x: value(0), hx: value(0), hy: value(0), y: value(0) }, aside: value(0), aim: 0, wait: 0
    };
}

/** Without movement. `g` is described in SLiquidTrack.qml */
function settle(s, g) {
    const p = g.half - g.inset;
    for (const o of [s.lag, s.bulge, s.mingle, s.horn0, s.horn1, s.aside]) { o.x = 0; o.v = 0; }
    s.lead.v = s.hx.v = s.hy.v = s.front.v = s.wide.v = 0;
    s.lead.x = s.lastTarget = g.target;
    s.speed = s.energy = s.waist = 0;
    const alone = g.kind === "progress" || g.kind === "switch" || g.kind === "slider"; // The drop comes only with a move
    s.hx.x = alone ? 0 : g.leadX;
    s.hy.x = alone ? 0 : g.leadY;
    s.clear.x = g.held ? 1 : 0;
    s.joined = true;
    s.running = false;
    s.glint = 2;
    s.shone = g.kind === "progress" && g.fraction >= 0.999;
    s.wide.x = p;
    s.side = 1;
    s.anchor = g.inset;
    if (g.kind === "switch") {
        const k = clamp((g.target - g.first) / Math.max(1, g.last - g.first), 0, 1);
        s.side = k > 0.98 ? -1 : 1;
        s.anchor = s.side > 0 ? g.inset : g.length - g.inset;
        s.front.x = k > 0.02 && s.side > 0 ? g.inset + p * 1.5 : g.inset;
        s.wide.x = s.side < 0 ? p : k > 0.02 ? p * 0.75 : 0;
    } else if (g.kind === "slider") {
        s.anchor = g.neutral;
        s.front.x = s.lead.x;
        s.side = s.front.x >= s.anchor ? 1 : -1;
    } else if (g.kind === "progress") {
        s.front.x = g.target;
    } else if (g.kind === "picker") {
        s.front.x = s.anchor = s.far.x = s.near = s.lead.x;
        s.far.v = s.wide.x = 0;
        s.fresh = false;
    } else if (g.kind === "stepper") {
        pads(s, g, 0);
    } else if (g.kind === "chase") {
        s.aim = g.length * 0.9;
        [s.lead, s.A.x, s.B.x].forEach((o, i) => o.x = g.length * (0.34 - i * 0.12));
        s.wide.x = 0;
    }
}

function pads(s, g, dt) { // Two halves: the pressed one swells into the other and goes after the finger. The outer end of the other stays
    const mid = g.length / 2, h0 = (mid - g.inset) / 2, w0 = g.half - g.inset;
    [[s.A, 1], [s.B, -1]].forEach(([d, half]) => {
        const p = g.pressed === half ? 1 : g.pressed ? -1 : 0, out = p > 0 ? h0 * 0.1 + Math.max(0, g.along * half) : 0;
        const into = p > 0 ? h0 * 0.5 + Math.max(0, -g.along * half) : p < 0 ? -h0 * 0.42 : 0, across = p > 0 ? g.across : 0;
        const goals = [[d.x, mid + half * (h0 + (out - into) / 2)], [d.hx, h0 + (out + into) / 2], [d.hy, w0 * (p > 0 ? 1.07 : 1) + Math.abs(across) / 2], [d.y, across / 2]];
        for (const [o, goal] of goals) if (dt) (p > 0 ? chase : pull)(o, goal, 480, p > 0 ? 24 : 19, dt); else { o.x = goal; o.v = 0; }
    });
}

function neck(s, g, dt, limit) { // Between the front of the pool and the back of the drop
    const p = Math.max(0, s.wide.x), dir = s.side, back = s.lead.x - dir * s.hx.x;
    s.gap = dir * (back - s.front.x);
    s.r0 = Math.min(p, s.hy.x * 1.15) * 0.86;
    s.r1 = s.hy.x * 0.82;
    // Horns start inside of the bodies, where these are as wide as the horns
    s.start = s.front.x - dir * p * 0.85;
    s.end = back + dir * s.hy.x * 0.85;
    const whole = Math.max(0.01, dir * (s.end - s.start));
    if (s.gap < 1.5) {
        if (!s.joined && p >= 0.6) { s.energy = Math.min(1.3, s.energy + 0.55); kick(s.bulge, p * 9); } // They meet again
        s.joined = true;
    }
    if (s.joined) {
        const far = clamp(s.gap / limit, 0, 1);
        s.waist = Math.min(s.r0, s.r1) * 0.95 * Math.pow(1 - far, 2.2) + 0.35;
        s.horn0.x = s.horn1.x = whole * (0.5 + 0.12 * (1 - far));
        s.horn0.v = s.horn1.v = 0;
        if (s.gap > limit || p < 0.6) { // Snaps: both sides spring away
            s.joined = false;
            s.torn = Math.max(s.horn0.x, 1); // Length of the horns when they came apart
            s.waist = 0;
            if (p >= 0.6) {
                kick(s.horn0, -limit * 5);
                kick(s.horn1, -limit * 5);
                kick(s.front, -dir * limit * 7);
                kick(s.lead, dir * limit * 5);
                kick(s.hx, -Math.min(limit * 5, s.hx.x * 6)); // A small drop would be squeezed flat
                kick(s.hy, Math.min(limit * 2.4, s.hy.x * 3));
                s.energy = Math.min(1.3, s.energy + 0.5);
            }
        }
    } else {
        pull(s.horn0, 0, 640, 32, dt);
        pull(s.horn1, 0, 640, 32, dt);
        s.horn0.x = clamp(s.horn0.x, 0, whole * 0.5);
        s.horn1.x = clamp(s.horn1.x, 0, whole * 0.5);
        s.waist = -smooth(2.2 * (1 - s.horn0.x / s.torn)); // The tips get round on the way back
        s.r0 *= smooth(s.horn0.x / Math.max(p, 1)); // A short horn is thin: it may not show on the body
        s.r1 *= smooth(s.horn1.x / Math.max(s.hy.x, 1));
    }
}

function carry(s, g, dt) { // The drop: springs to its target, under the finger it is exactly there
    if (g.grabbed) {
        chase(s.lag, 0, 420, 34, dt);
        const x = g.target + s.lag.x + g.over;
        s.lead.v += ((x - s.lead.x) / dt - s.lead.v) * (1 - Math.exp(-dt * 30));
        s.lead.x = x;
    } else {
        pull(s.lead, g.target + g.over, 210, 23, dt);
        s.lag.x = s.lead.x - g.target;
        s.lag.v = 0;
    }
}

function wall(s, g, gap) { // The ends of the tube are hard for the drop
    const low = gap + s.hx.x, high = g.length - low, x = clamp(s.lead.x, Math.min(low, high), Math.max(low, high));
    if (x !== s.lead.x) { s.lead.x = x; s.lead.v *= -0.2; }
}

function under(s, g, dt, size) { // The drop that is carried under the thumb. The thumb has springs of its own: SKnobMotion.qml
    s.lead.v += ((g.target - s.lead.x) / dt - s.lead.v) * (1 - Math.exp(-dt * 60));
    s.lead.x = g.target;
    const rush = Math.tanh(Math.abs(s.lead.v) / (g.length * 0.9 + 160));
    pull(s.hx, size * (1 + 0.5 * rush), 420, 26, dt);
    pull(s.hy, size * (1 - 0.2 * rush), 420, 26, dt);
    s.hx.x = Math.max(0, s.hx.x);
    s.hy.x = Math.max(0, s.hy.x);
}

const steps = {
    switch: (s, g, dt) => {
        const p = g.half - g.inset, k = clamp((g.target - g.first) / Math.max(1, g.last - g.first), 0, 1);
        const gone = s.side > 0 ? k : 1 - k, blob = p * 1.5, all = g.length - g.inset * 2, long = s.side * (s.front.x - s.anchor);
        under(s, g, dt, gone > 0.02 || g.hint ? g.leadX : 0); // None at rest: a disabled thumb is seen through
        let goal = blob, wide = p * 0.75;
        if (s.side > 0) { // Turning on: a little pool wells up behind the thumb
            if (gone > 0.9) { goal = all; wide = p; }
            else if (gone < 0.01 && !g.hint) wide = 0;
        } else if (gone < 0.12) { goal = all; wide = p; } // Turning off: the pool draws back to its end, then dries up
        else if (gone > 0.82) { goal = s.wide.x * 2; wide = 0; }
        const filling = goal === all;
        if (s.side > 0 && gone > 0.01 && gone < 0.4 && s.wide.x < 0.5) { // It was waiting under the thumb, out of sight
            s.wide.x = p * 0.6;
            s.front.x = Math.max(s.anchor + p, Math.min(s.anchor + blob, s.lead.x - s.anchor));
            s.joined = true;
        }
        pull(s.front, s.anchor + s.side * goal, filling ? 300 : 420, filling ? 25 : 32, dt);
        pull(s.wide, wide, wide ? 420 : 240, wide ? 30 : 27, dt);
        s.wide.x = clamp(s.wide.x, 0, p);
        if (!wide && s.side < 0) { s.front.x = s.anchor - s.wide.x * 2; s.front.v = 0; } // Dries up as a round drop
        const edge = s.side > 0 ? g.length - g.inset : g.inset; // Glass is hard
        if (s.side * (s.front.x - edge) > 0) { s.front.x = edge; s.front.v *= -0.25; }
        if (s.side * (s.front.x - s.anchor) < 0) { s.front.x = s.anchor; s.front.v = 0; }
        const away = s.side > 0 ? g.last - s.anchor : s.anchor - g.first; // The widest gap there can be is left at two thirds
        neck(s, g, dt, Math.max(4, (away - g.leadX - blob) * 0.62));
        if (s.side > 0 && filling && all - long < 1) { s.side = -1; s.anchor = g.length - g.inset; s.front.x = g.inset; s.front.v = 0; s.joined = true; }
        else if (s.side < 0 && wide === 0 && s.wide.x < 0.4) { s.side = 1; s.anchor = s.front.x = g.inset; s.front.v = 0; s.wide.x = s.wide.v = 0; s.joined = true; }
    },
    slider: (s, g, dt) => {
        under(s, g, dt, g.held || Math.abs(s.lead.v) > 30 ? g.leadX : 0);
        s.anchor = g.neutral;
        pull(s.wide, g.half - g.inset, 300, 30, dt);
        pull(s.front, s.lead.x, s.joined ? 260 : 210, s.joined ? 26 : 23, dt); // Heavier than the drop: it comes after
        s.front.x = clamp(s.front.x, g.inset, g.length - g.inset);
        s.side = s.lead.x >= s.anchor ? 1 : -1;
        neck(s, g, dt, 26 + g.half * 3);
    },
    progress: (s, g, dt) => {
        const p = g.half - g.inset, r = Math.max(p * 0.98, 1);
        pull(s.wide, p, 300, 30, dt);
        if (s.running) { // A drop goes first and shows the new value, the pool comes and drinks it
            pull(s.lead, g.target - r * 0.9, 230, 21, dt);
            const rush = Math.tanh(Math.abs(s.lead.v) / 420);
            pull(s.hx, (g.cells ? g.leadX : r) * (1 + 0.5 * rush), 420, 24, dt);
            pull(s.hy, r * (1 - 0.2 * rush), 420, 24, dt);
            if (!g.ring) wall(s, g, g.inset);
            if ((s.front.x > s.lead.x + s.hx.x * 0.4 && Math.abs(s.lead.x - g.target) < p * 3) || (Math.abs(g.target - s.front.x) < 1 && Math.abs(s.front.v) < 30)) {
                s.running = false;
                s.hx.x = s.hy.x = s.hx.v = s.hy.v = 0;
                kick(s.bulge, p * 14);
                s.energy = Math.min(1.3, s.energy + 0.8);
                s.joined = true;
            }
        }
        const end = clamp(g.target, g.inset, g.ring ? 1e6 : g.length - g.inset);
        pull(s.front, end, s.running ? 62 : 150, s.running ? 13 : 21, dt);
        s.front.x = clamp(s.front.x, g.inset, g.ring ? 1e6 : g.length - g.inset);
        if (s.running) neck(s, g, dt, 8 + p * 3.4); else { s.waist = 0; s.horn0.x = s.horn1.x = 0; }
        pull(s.bulge, p * 0.3 * Math.tanh(s.front.v / 160), 330, 15, dt);
        s.energy = Math.min(1.3, s.energy + Math.abs(s.front.v) * dt * 0.006);
        if (g.calm) s.energy *= Math.exp(-dt * 6);
        const full = g.fraction >= 0.999;
        if (!full) s.shone = false;
        else if (!s.shone && !g.calm && Math.abs(end - s.front.x) < 1) { s.shone = true; s.glint = -0.25; }
        if (s.glint < 1.4) s.glint += dt * 1.5;
    },
    picker: (s, g, dt) => {
        carry(s, g, dt);
        const p = g.leadY, away = g.grabbed ? 0 : smooth(Math.abs(g.target - s.lead.x) / (g.leadX * 1.1) - 0.1), up = clamp(s.clear.x, 0, 1.2);
        pull(s.hx, g.leadX + (Math.max(p, g.leadX * 0.55) - g.leadX) * away + 3 * up, 330, 21, dt);
        pull(s.hy, p * (1 - 0.16 * away) + 3 * up, 440, 21, dt);
        (g.held ? chase : pull)(s.aside, g.held ? g.across : 0, 440, g.held ? 30 : 17, dt);
        if (!g.grabbed) wall(s, g, 0);
        // The old plate empties from its far end. Its rest waits at the end the drop goes over, then goes after it on the neck
        const way = g.target - s.lead.x, inside = s.wide.x < 0.3 || Math.max(Math.abs(s.front.x - s.lead.x), Math.abs(s.far.x - s.lead.x)) <= s.hx.x + 0.5;
        if (s.fresh && inside) leave(s, way > 0 ? 1 : -1); // Now, or when the drop has drunk what it had left before
        const ahead = way * s.side < 0, back = s.lead.x - s.side * s.hx.x; // ahead: it comes back for the rest
        pull(s.wide, away > 0.05 && !ahead ? p * (0.45 + 0.35 * away) : 0, 300, 27, dt);
        s.wide.x = clamp(s.wide.x, 0, p);
        pull(s.front, s.side * Math.max(s.side * s.near, s.side * back), 330, 27, dt);
        const loose = s.side * (back - s.front.x) - leash(g);
        if (loose > 0) { s.front.x += s.side * loose; s.front.v = s.lead.v; }
        s.far.v -= s.front.v; // Its own speed is counted from the front, so a long way does not make it longer
        pull(s.far, s.front.x - s.side * s.wide.x * 2, 330, 31, dt);
        s.far.v += s.front.v;
        s.far.x += s.front.v * dt;
        if (s.side * (s.front.x - s.far.x) < 0) { s.far.x = s.front.x; s.far.v = s.front.v; }
        s.anchor = s.far.x;
        if (s.wide.x > 0.3) neck(s, g, dt, leash(g) * 2); else { s.waist = 0; s.horn0.x = s.horn1.x = 0; }
    },
    stepper: (s, g, dt) => pads(s, g, dt),
    chase: (s, g, dt) => { // The first one runs, the others are on longer springs
        const r = g.half - g.inset, all = g.ring ? 1e9 : g.length;
        pull(s.lead, s.aim, g.ring ? 26 : 34, g.ring ? 8.4 : 9.4, dt);
        pull(s.A.x, s.lead.x, 74, 13, dt);
        pull(s.B.x, s.A.x.x, 74, 13, dt);
        if (Math.abs(s.aim - s.lead.x) < g.length * 0.03 && Math.abs(s.B.x.x - s.lead.x) < r * 1.6) { // All together: again
            if (g.ring) s.aim += g.length * 0.72; else s.aim = s.aim > g.length / 2 ? g.length * 0.1 : g.length * 0.9;
        }
        if (g.ring && s.B.x.x > g.length * 4) for (const o of [s.lead, s.A.x, s.B.x]) o.x -= g.length * 4;
        if (g.ring && s.aim > g.length * 5) s.aim -= g.length * 4;
        [[s.lead, s.hx, s.hy, 1], [s.A.x, s.A.hx, s.A.hy, 0.94], [s.B.x, s.B.hx, s.B.hy, 0.84]].forEach(([at, hx, hy, size]) => {
            const rush = Math.tanh(Math.abs(at.v) / 260);
            pull(hx, r * size * (1.25 + 1.5 * rush), 300, 20, dt);
            pull(hy, r * size * (1 - 0.18 * rush), 300, 20, dt);
            at.x = clamp(at.x, r * 1.2, all - r * 1.2);
        });
    }
};

/** Of a picker: the widest gap between the drop and what it draws after it, px. Together they are one selection */
function leash(g) { return g.leadY * 1.2; }
function leave(s, dir) { // What stays behind starts as the whole plate, so the first frame shows no change
    s.fresh = false;
    s.side = dir;
    s.near = s.front.x = s.lead.x + dir * s.hx.x;
    s.far.x = s.anchor = s.lead.x - dir * s.hx.x;
    s.wide.x = s.hy.x;
    s.front.v = s.far.v = s.wide.v = 0;
    s.joined = true;
}

/** A change of the goal. Starts the drop of a progress or what stays behind in a picker */
function retarget(s, g, before) {
    if (g.kind === "progress") {
        const more = g.target - Math.max(s.front.x, before);
        if (s.running && g.target < s.lead.x) s.running = false, s.hx.x = s.hy.x = 0;
        if (!s.running && more > g.half * 1.3 && !g.calm) {
            const p = g.half - g.inset;
            s.running = s.joined = true;
            s.lead.x = s.front.x - p * 0.2;
            s.lead.v = Math.max(60, s.front.v);
            s.hx.x = s.hy.x = p * 0.8;
            s.hx.v = s.hy.v = 0;
            s.side = 1;
        }
    } else if (g.kind === "picker" && !g.grabbed) {
        s.fresh = Math.abs(g.target - s.lead.x) >= g.leadX * 0.6;
        s.near = s.front.x; // A rest on its way goes on from where it is
    }
}

/** One frame. Returns false when all is still */
function step(s, g, total) {
    if (!(total > 0)) return true; // The first frame of a clock may take no time
    const n = Math.max(1, Math.ceil(total / 0.003)), dt = total / n;
    s.time += total * Math.min(1, s.energy + 0.0);
    for (let i = 0; i < n; i++) {
        pull(s.clear, g.held ? 1 : 0, g.held ? 420 : 260, g.held ? 30 : 24, dt);
        steps[g.kind](s, g, dt);
        if (g.kind !== "progress") pull(s.bulge, 0, 330, 15, dt);
        s.mingle.x = g.kind === "stepper" ? 0 : 1;
    }
    if (g.kind === "switch" || g.kind === "slider") s.energy = Math.min(1.2, s.energy + Math.abs(s.lead.v) * total * 0.004);
    s.energy *= Math.exp(-total * 1.9);
    if (s.energy < 0.015) s.energy = 0;
    if (g.kind === "chase") return true;
    const still = (o, goal, near) => Math.abs(o.v) < 0.8 && (goal === undefined || Math.abs(o.x - goal) < near);
    const quiet = g.kind === "stepper" ? [s.A, s.B].every(d => still(d.x) && still(d.hx) && still(d.hy) && still(d.y) && Math.abs(d.hx.v) < 0.3)
        : (g.kind === "progress" ? !s.running && s.glint >= 1.4 : (g.kind === "picker" ? still(s.lead, g.target + g.over, 0.06) : Math.abs(s.lead.v) < 0.8) && still(s.hx) && still(s.hy)) && still(s.front) && still(s.wide) && still(s.aside, g.held ? g.across : 0, 0.05) && still(s.bulge, 0, 0.05);
    return !(quiet && s.energy === 0 && still(s.clear, g.held ? 1 : 0, 0.005) && Math.abs(s.clear.v) < 0.05);
}
