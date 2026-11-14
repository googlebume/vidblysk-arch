.pragma library
// The mathematics of motion: exact springs, timing curves, Animation, Transaction, keyframes, projection, rubber band.
// import "SAnimMath.js" as Anim   ->   Anim.easeInOut(0.4).delay(0.1).repeatForever()

// --- Spring ---------------------------------------------------------------------------------------------------------

function dampingFor(bounce) { return bounce >= 0 ? 1 - Math.min(1, bounce) : 1 / (1 + Math.max(-0.99, bounce)); }
function bounceFor(damping) { return damping <= 1 ? 1 - damping : 1 / damping - 1; }
/** Mass, stiffness, damping -> [response, dampingFraction] */
function fromPhysics(mass, stiffness, damping) {
    return [2 * Math.PI * Math.sqrt(mass / stiffness), damping / (2 * Math.sqrt(stiffness * mass))];
}
/** Moves a spring by `t` seconds. `d`: distance from the target, `v`: speed. The exact solution, so the size of the step does not matter. */
function springStep(d, v, t, response, damping) {
    const w = 2 * Math.PI / Math.max(0.001, response), z = Math.max(0, damping);
    if (Math.abs(z - 1) < 1e-5) {
        const b = v + w * d, e = Math.exp(-w * t);
        return [(d + b * t) * e, (b - w * (d + b * t)) * e];
    }
    if (z < 1) {
        const wd = w * Math.sqrt(1 - z * z), e = Math.exp(-z * w * t), c = Math.cos(wd * t), s = Math.sin(wd * t), b = (v + z * w * d) / wd;
        return [e * (d * c + b * s), e * (-z * w * (d * c + b * s) + wd * (b * c - d * s))];
    }
    const q = w * Math.sqrt(z * z - 1), r1 = -z * w + q, r2 = -z * w - q, c2 = (v - r1 * d) / (r2 - r1), c1 = d - c2;
    const e1 = Math.exp(r1 * t), e2 = Math.exp(r2 * t);
    return [c1 * e1 + c2 * e2, c1 * r1 * e1 + c2 * r2 * e2];
}
/** How far the spring can still go: zero only when it is at the target and stands still */
function springEnergy(d, v, response) { const s = v * response / (2 * Math.PI); return Math.sqrt(d * d + s * s); }
/** Spring.settlingDuration: until what is left cannot be seen */
function settlingDuration(response, damping, velocity) {
    let d = -1, v = velocity || 0, t = 0;
    const dt = response / 20;
    while (t < response * 40 && springEnergy(d, v, response) > 0.001) { [d, v] = springStep(d, v, dt, response, damping); t += dt; }
    return t;
}

// --- UnitCurve ------------------------------------------------------------------------------------------------------

function bezier(x1, y1, x2, y2, x) {
    if (x <= 0) return 0;
    if (x >= 1) return 1;
    const at = (a, b, s) => 3 * a * s * (1 - s) * (1 - s) + 3 * b * s * s * (1 - s) + s * s * s;
    let low = 0, high = 1;
    for (let i = 0; i < 32; i++) { const mid = (low + high) / 2; if (at(x1, x2, mid) < x) low = mid; else high = mid; }
    return at(y1, y2, (low + high) / 2);
}

// --- Animation ------------------------------------------------------------------------------------------------------

/** duration: the perceived one, for completions. total: until it is really over. at(t): progress, 0 to 1 and past it for bouncy ones */
function Animation(duration, total, at, spring) {
    this.duration = duration;
    this.total = total;
    this.at = at;
    this.spring = spring || null; // [response, dampingFraction]. Only these take over the speed
}
Animation.prototype.delay = function (seconds) {
    return new Animation(this.duration + seconds, this.total + seconds, t => t <= seconds ? 0 : this.at(t - seconds));
};
Animation.prototype.speed = function (factor) {
    const f = Math.max(0.001, factor);
    return this.spring ? springOf(this.spring[0] / f, this.spring[1]) : new Animation(this.duration / f, this.total / f, t => this.at(t * f));
};
Animation.prototype.repeatCount = function (count, autoreverses) {
    const back = autoreverses !== false, one = this.total;
    return new Animation(count === Infinity ? Infinity : one * (count - 1) + this.duration, one * count, t => {
        if (t >= one * count) return 1;
        const turn = Math.floor(t / one), local = t - turn * one;
        return this.at(back && turn % 2 ? one - local : local);
    });
};
Animation.prototype.repeatForever = function (autoreverses) { return this.repeatCount(Infinity, autoreverses); };

function timingCurve(x1, y1, x2, y2, duration) {
    const d = duration === undefined ? 0.35 : Math.max(0.001, duration);
    return new Animation(d, d, t => bezier(x1, y1, x2, y2, t / d));
}
function linear(duration) { return timingCurve(1 / 3, 1 / 3, 2 / 3, 2 / 3, duration); }
function easeIn(duration) { return timingCurve(0.42, 0, 1, 1, duration); }
function easeOut(duration) { return timingCurve(0, 0, 0.58, 1, duration); }
function easeInOut(duration) { return timingCurve(0.42, 0, 0.58, 1, duration); }
function springOf(response, damping) {
    return new Animation(response, settlingDuration(response, damping), t => t <= 0 ? 0 : 1 + springStep(-1, 0, t, response, damping)[0], [response, damping]);
}
function spring(duration, bounce) { return springOf(duration === undefined ? 0.5 : duration, dampingFor(bounce || 0)); }
function smooth(duration, extraBounce) { return spring(duration, extraBounce || 0); }
function snappy(duration, extraBounce) { return spring(duration, 0.15 + (extraBounce || 0)); }
function bouncy(duration, extraBounce) { return spring(duration, 0.3 + (extraBounce || 0)); }
function interactiveSpring(response, damping) { return springOf(response === undefined ? 0.15 : response, damping === undefined ? 0.86 : damping); }
/** Does not take over the speed: a new one is added on top of the old one */
function interpolatingSpring(stiffness, damping, mass, initialVelocity) {
    const [r, z] = fromPhysics(mass || 1, stiffness, damping), v = initialVelocity || 0;
    return new Animation(r, settlingDuration(r, z, v), t => t <= 0 ? 0 : 1 + springStep(-1, v, t, r, z)[0]);
}
/** CustomAnimation: at(t) gives the progress for `duration` seconds */
function custom(duration, at) { return new Animation(duration, duration, t => t >= duration ? 1 : at(t)); }
const presets = { linear: linear, easeIn: easeIn, easeOut: easeOut, easeInOut: easeInOut, spring: spring, smooth: smooth, snappy: snappy,
    bouncy: bouncy, interactiveSpring: interactiveSpring };
/** "smooth", an Animation or null -> an Animation or null */
function resolve(animation) { return typeof animation === "string" ? (presets[animation] ? presets[animation]() : null) : animation || null; }

// --- Transaction ----------------------------------------------------------------------------------------------------

const transactions = [];
function transaction() { return transactions.length ? transactions[transactions.length - 1] : null; }
/** Transaction: { animation, disablesAnimations, completion, criteria }. criteria: logicallyComplete or removed */
function withTransaction(change, body) {
    const t = Object.assign({ animation: null, disablesAnimations: false, completion: null, criteria: "logicallyComplete", waiting: 1 }, change);
    transactions.push(t);
    try { body(); } finally { transactions.pop(); leave(t); }
}
/** Everything that `body` changes moves with this animation. `completion` comes when all of it has arrived */
function withAnimation(animation, body, completion, criteria) {
    withTransaction({ animation: resolve(animation === undefined ? "smooth" : animation), completion: completion || null, criteria: criteria || "logicallyComplete" }, body);
}
function enter(t) { if (t) t.waiting++; }
function leave(t) { if (t && --t.waiting === 0 && t.completion) t.completion(); }

// --- Keyframes ------------------------------------------------------------------------------------------------------

function linearKeyframe(to, duration, curve) { return { kind: "linear", to: to, duration: duration, curve: curve || null }; }
function cubicKeyframe(to, duration, startVelocity, endVelocity) { return { kind: "cubic", to: to, duration: duration, from: startVelocity, end: endVelocity }; }
function springKeyframe(to, duration, response, damping) {
    const r = response || 0.5, z = damping === undefined ? 1 : damping;
    return { kind: "spring", to: to, duration: duration || settlingDuration(r, z), response: r, damping: z };
}
function moveKeyframe(to) { return { kind: "move", to: to, duration: 0 }; }

/** KeyframeTrack: a list of keyframes from `initial`. Gives { duration, at(t) } */
function keyframeTrack(initial, frames) {
    const parts = [];
    let time = 0, value = initial, speed = 0;
    frames.forEach((f, i) => {
        const next = frames[i + 1], slope = f.duration > 0 ? (f.to - value) / f.duration : 0, from = value, start = time, last = i === frames.length - 1;
        let at, end = 0;
        if (f.kind === "linear") {
            at = f.curve ? p => from + (f.to - from) * f.curve(p / f.duration) : p => from + slope * p;
            end = f.curve ? 0 : slope;
        } else if (f.kind === "cubic") {
            const v0 = f.from !== undefined ? f.from : speed, d = f.duration;
            // A smooth curve through the neighbours: Catmull-Rom
            end = f.end !== undefined ? f.end : last || !next || next.kind === "move" ? 0
                : next.kind === "linear" ? (next.to - f.to) / next.duration : (next.to - from) / (d + next.duration);
            const v1 = end;
            at = p => { const s = p / d, s2 = s * s, s3 = s2 * s;
                return (2 * s3 - 3 * s2 + 1) * from + (s3 - 2 * s2 + s) * d * v0 + (3 * s2 - 2 * s3) * f.to + (s3 - s2) * d * v1; };
        } else if (f.kind === "spring") {
            const v0 = speed;
            at = p => f.to + springStep(from - f.to, v0, p, f.response, f.damping)[0];
            end = springStep(from - f.to, v0, f.duration, f.response, f.damping)[1];
        }
        if (f.kind !== "move") parts.push({ start: start, end: start + f.duration, at: at });
        else parts.push({ start: start, end: start, at: () => f.to });
        value = f.kind === "spring" ? at(f.duration) : f.to;
        speed = end;
        time += f.duration;
    });
    const final = value;
    return { duration: time, at: t => {
        if (t >= time) return final;
        const part = parts.find(p => t < p.end);
        return part ? part.at(Math.max(0, t - part.start)) : final;
    } };
}

// --- Gestures -------------------------------------------------------------------------------------------------------

/** Where a scroll would coast to. The code from "Designing Fluid Interfaces". rate: 0.998 normal, 0.99 fast */
function project(velocity, rate) { const r = rate || 0.998; return velocity / 1000 * r / (1 - r); }
/** The part of `over` that is shown past an edge. size: the length of the container */
function rubberBand(over, size) { const a = Math.abs(over); return Math.sign(over) * a * size * 0.55 / (size + 0.55 * a); }
function rubberClamp(value, low, high, size) {
    return value < low ? low + rubberBand(value - low, size) : value > high ? high + rubberBand(value - high, size) : value;
}
function clamp(value, low, high) { return Math.max(low, Math.min(high, value)); }
function nearest(points, x, y) { // index of the closest [x, y]
    let best = 0, least = Infinity;
    points.forEach((p, i) => { const d = Math.hypot(p[0] - x, p[1] - y); if (d < least) { least = d; best = i; } });
    return best;
}
/** Speed from the last samples [ms, x, y]. A pointer that stood still before the release has none */
function velocityOf(samples, now) {
    const recent = samples.filter(s => now - s[0] <= 90);
    if (recent.length < 2 || now - recent[recent.length - 1][0] > 60) return [0, 0];
    const a = recent[0], b = recent[recent.length - 1], dt = Math.max(8, b[0] - a[0]) / 1000;
    return [(b[1] - a[1]) / dt, (b[2] - a[2]) / dt];
}
