.pragma library
// AnyTransition: what a view looks like before it comes and after it has left.
// import "SAnimTransitions.js" as T   ->   T.move("bottom").combined(T.opacity())

const identityLook = { x: 0, y: 0, scale: 1, opacity: 1, blur: 0, rotation: 0, anchor: null };
/** enter(size), leave(size): the look at .willAppear and at .didDisappear */
function Transition(enter, leave) { this.enter = enter; this.leave = leave || enter; }
function join(a, b) {
    return { x: a.x + b.x, y: a.y + b.y, scale: a.scale * b.scale, opacity: a.opacity * b.opacity, blur: Math.max(a.blur, b.blur),
        rotation: a.rotation + b.rotation, anchor: b.anchor || a.anchor };
}
function look(change) { return Object.assign({}, identityLook, change); }
Transition.prototype.combined = function (other) { return new Transition(s => join(this.enter(s), other.enter(s)), s => join(this.leave(s), other.leave(s))); };

const sides = { top: [0, -1], bottom: [0, 1], leading: [-1, 0], trailing: [1, 0] };
const opposite = { top: "bottom", bottom: "top", leading: "trailing", trailing: "leading" };
function toward(edge) { const d = sides[edge] || sides.leading; return s => look({ x: d[0] * s.width, y: d[1] * s.height }); }

function identity() { return new Transition(() => look({})); }
function opacity() { return new Transition(() => look({ opacity: 0 })); }
/** anchor: UnitPoint, [0.5, 0.5] is the center */
function scale(amount, anchor) { return new Transition(() => look({ scale: amount === undefined ? 0.001 : Math.max(0.001, amount), anchor: anchor || null })); }
function offset(x, y) { return new Transition(() => look({ x: x, y: y })); }
function move(edge) { return new Transition(toward(edge)); }
function slide() { return asymmetric(move("leading"), move("trailing")); }
/** The new one comes from the edge, the old one leaves to the opposite edge, both fade */
function push(from) { return asymmetric(move(from), move(opposite[from] || "trailing")).combined(opacity()); }
function blurReplace(up) {
    return up ? new Transition(() => look({ opacity: 0, blur: 1, scale: 0.8 }), () => look({ opacity: 0, blur: 1, scale: 1.2 }))
        : new Transition(() => look({ opacity: 0, blur: 1, scale: 0.85 }));
}
function asymmetric(insertion, removal) { return new Transition(insertion.enter, removal.leave); }
/** Transition protocol: body(phase, size) with phase -1 before, 1 after. Gives { x, y, scale, opacity, blur, rotation, anchor } */
function custom(body) { return new Transition(s => look(body(-1, s)), s => look(body(1, s))); }

function resolve(t) {
    if (typeof t !== "string") return t || opacity();
    const named = { opacity: opacity, scale: scale, slide: slide, blurReplace: blurReplace, identity: identity };
    return named[t] ? named[t]() : opacity();
}
