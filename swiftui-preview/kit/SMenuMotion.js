.pragma library
// Springs for many numbers at once: menus, quick actions, tiles and the dock share one clock each.

/** Moves now[] to goal[]. Changes `now` and `speed` in place, true while something still moves. stiffness and damping: numbers or arrays */
function run(now, speed, goal, stiffness, damping, time) {
    const steps = Math.max(1, Math.ceil(time / 0.005)), dt = time / steps;
    let moving = false;
    for (let i = 0; i < goal.length; i++) {
        const k = stiffness.length ? stiffness[i] : stiffness, c = damping.length ? damping[i] : damping;
        for (let s = 0; s < steps; s++) {
            speed[i] += ((goal[i] - now[i]) * k - speed[i] * c) * dt;
            now[i] += speed[i] * dt;
        }
        if (Math.abs(goal[i] - now[i]) > 0.08 || Math.abs(speed[i]) > 2) moving = true;
        else { now[i] = goal[i]; speed[i] = 0; }
    }
    return moving;
}
/** Response, s, with which a menu and quick actions come and go: there as soon as SAlert is, gone no later. Lags and edges are parts of these */
var appear = 0.22, vanish = 0.145;
/** [stiffness, damping] of a spring given as in SwiftUI. theme: Theme, with the pace and the bounce the user has set */
function spring(theme, response, fraction) {
    const w = 2 * Math.PI / Math.max(0.08, response * theme.springPace);
    return [w * w, 2 * theme.springDamping(fraction) * w];
}
/** Like run, but the goal itself is led there softly, lag[i] in seconds: it starts without a jerk. aim[] is kept by the caller */
function chase(now, speed, aim, goal, stiffness, damping, lag, time) {
    let far = false;
    const steps = Math.max(1, Math.ceil(time / 0.008)), dt = time / steps;
    for (let s = 0; s < steps; s++) {
        for (let i = 0; i < goal.length; i++) aim[i] += (goal[i] - aim[i]) * (lag[i] > 0 ? 1 - Math.exp(-dt / lag[i]) : 1);
        far = run(now, speed, aim, stiffness, damping, dt);
    }
    for (let i = 0; i < goal.length; i++) if (Math.abs(goal[i] - aim[i]) > 0.08) far = true;
    return far;
}
/** 0 before a, 1 after b, smooth between */
function smooth(a, b, v) { const t = clamp((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); }
/** Edges of a rectangle: left, top, right, bottom. The ones that lead are quick, the others catch up. */
function lead(now, goal, quick, slow) {
    const right = goal[0] + goal[2] > now[0] + now[2], down = goal[1] + goal[3] > now[1] + now[3];
    return [right ? slow : quick, down ? slow : quick, right ? quick : slow, down ? quick : slow];
}
function mix(a, b, t) { return a + (b - a) * t; }
function clamp(v, low, high) { return Math.max(low, Math.min(high, v)); }
/** Resists more the further it is pulled */
function rubber(distance, limit) { return distance * limit / (limit + Math.abs(distance)); }
