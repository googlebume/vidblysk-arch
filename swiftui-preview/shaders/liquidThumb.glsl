// The thumb of a switch and of a slider: one lens, whatever track it lies on. No uniforms here. Included by liquidLensFlow.frag
// and liquidLens.frag. Reference: the held switch of the shell. x goes along the track, h: half size of the lens.
//
// body: height of the track of a switch with a thumb of this size. The optics are counted from it and never from the real
// track, so a thin, a tall and an upright one are bent the same.
float capsule(vec2 p, vec2 h) {
    float r = min(h.x, h.y);
    vec2 q = abs(p) - h + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
vec2 capsuleSlope(vec2 p, vec2 h) {
    return normalize(vec2(capsule(p + vec2(0.5, 0.0), h) - capsule(p - vec2(0.5, 0.0), h),
                          capsule(p + vec2(0.0, 0.5), h) - capsule(p - vec2(0.0, 0.5), h)) + 1e-5);
}
struct Lens { vec2 seen; float across; float full; }; // Place on the track, how much it is squeezed across, how much of a switch it is
Lens lensAt(vec2 p, vec2 h, float d, vec2 n, float edge, float body, float trackHeight, float speed, float bending) {
    float r = min(h.x, h.y), full = smoothstep(0.5, 0.9, body * 0.5 / h.y);
    float zoom = mix(mix(0.72, 1.0, edge * edge), 1.22, full); // Larger in the middle, squeezed towards the rim
    float bend = edge * edge * edge * r * mix(-0.30, -0.25, full); // Outwards: what the rim covers stays in sight, bent
    float side = p.x / h.x;
    // The track runs along the flat way of the capsule, so only what the bending does to its outline can be seen. It fans
    // out around the curved ends. In motion the liquid falls behind: the end it leaves fills up, the end in front gets thin
    float rush = min(abs(speed), 1.0), ahead = clamp(side * 1.3, -1.0, 1.0) * clamp(speed, -1.2, 1.2); // > 0 at the end in front
    float fan = clamp(0.60 - 0.60 * ahead, 0.0, 0.97) * smoothstep(0.2, 1.0, abs(side)) * edge * edge * (3.0 - 2.0 * edge);
    float narrow = 1.0 + 0.55 * rush * (1.0 - edge * edge) * (1.0 - 0.6 * full) + 0.9 * max(ahead, 0.0) * edge;
    // Away from the ends the track is not made taller: only the bent part reaches for the rim
    float level = mix(mix(1.05, 1.5, full), zoom, smoothstep(0.35, 1.0, abs(side)));
    // The one difference: drawn smaller, a thin track would be a hair. It is drawn as large as a switch shows its own:
    // the same part of the lens, half way
    float thin = smoothstep(0.75, 0.25, trackHeight / body);
    level *= mix(1.0, 0.62, thin);
    float across = level * narrow * (1.0 - fan);
    vec2 s = vec2(p.x * zoom - n.x * bend * (1.0 + 1.6 * ahead), (p.y * level - n.y * bend * (1.0 - abs(n.x))) * narrow * (1.0 - fan));
    return Lens(mix(p, s, bending), max(mix(1.0, across, bending), 0.1), full);
}
// Two horns with a waist between them. After it snaps they shrink back into the bodies, with a tip that gets round: a.w < 0 tells
// how round, 0 to -1. x: from the start, len: of the whole
float hornShape(float s, float blunt) { // s: 1 at the body, 0 at the tip
    float u = 1.0 - s, u2 = u * u;
    return mix(s * s * s, (1.0 - 0.2 * u2) * sqrt(max(1.0 - u2 * u2, 0.0)), blunt);
}
float neckShape(float x, float y, float len, vec4 a, vec4 b) {
    if (len < 0.5 || (a.y < 0.2 && b.y < 0.2)) return 1e3;
    float s = clamp(1.0 - max(x, 0.0) / max(a.y, 0.01), 0.0, 1.0), t = clamp(1.0 - max(len - x, 0.0) / max(b.y, 0.01), 0.0, 1.0);
    float blunt = clamp(-a.w, 0.0, 1.0), waist = max(a.w, 0.0);
    float wide = waist + (a.z - waist) * hornShape(s, blunt) + (b.z - waist) * hornShape(t, blunt);
    if (wide < 0.15) return max(max(abs(y), -x), x - len) + 1.0;
    float slope = min(3.0 * (a.z * s * s / max(a.y, 1.0) + b.z * t * t / max(b.y, 1.0)), 1.3);
    return max((abs(y) - wide) / sqrt(1.0 + slope * slope * 0.6), max(-x, x - len));
}
