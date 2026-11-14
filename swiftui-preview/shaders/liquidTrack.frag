#version 440
#extension GL_GOOGLE_include_directive : require
// A control of liquid glass: a tube (the track), a pool of color in it, up to three drops and the neck between the pool and
// the first drop. All of it is one signed-distance field with a smooth union. Straight, upright or bent into a ring.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float ring;       // Radius of the ring, 0: straight
    float upright;    // 1: x of the liquid goes up
    float melt;       // px, how early drops flow together
    float dark;
    float mingle;     // 0: the first drop is a body of its own, 1: its color runs into the pool
    float clear;      // 0: the first drop is milky, 1: a clear lens
    float cells;      // Of a level indicator, 0: none
    float hard;       // 1: the paints do not blend
    vec2 size;
    vec2 origin;      // Start of the track (straight) or the middle of the ring
    vec4 tube;        // from, to, half width, corner. Half width 0: none
    vec4 pool;        // from, to, half width, bulge of the front
    vec4 lead;        // center, half length, half width, corner
    vec4 dropA;
    vec4 dropB;
    vec4 neckA;       // start, length of the horn, half width at the start, waist
    vec4 neckB;       // end, length of the horn, half width at the end, +1 or -1: where the front of the pool looks
    vec4 wave;        // amplitude px, time, glint (0 to 1 along the pool, outside: none), strength of the light
    vec4 pointer;     // x, y in px of the item, reach, strength
    vec4 shade;       // Colors come premultiplied
    vec4 glassColor;  // Of the tube
    vec4 leadColor;
    vec4 dropColor;
    mat4 paints;
    vec4 stops;       // Places of the paints along the pool, px
    vec4 aside;       // Of a picker or a stepper: how far lead, dropA, dropB are off the middle line, and the gap to the tube at rest
    vec4 give;        // px, how softly the tube goes round lead, dropA, dropB where they reach out. 0: they lie inside. w: 1 is the plain look, colors without glass
    float bending;   // Theme.glassBend: 0 is flat glass, 1 the lens of the kit
    float gleam;     // Theme.glassRim: light of the edge
};
layout(binding = 1) uniform sampler2D under;
#include "liquidThumb.glsl"
const float PI = 3.14159265;

float around(float x) { // The shorter way round the ring
    if (ring <= 0.0) return x;
    float c = 2.0 * PI * ring;
    return x - c * floor(x / c + 0.5);
}
float box(vec2 p, vec2 h, float r) {
    r = min(r, min(h.x, h.y));
    vec2 q = abs(p) - h + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float join(float a, float b, float k) {
    float h = max(k - abs(a - b), 0.0) / max(k, 0.001);
    return min(a, b) - h * h * k * 0.25;
}
float drop(vec2 p, vec4 d) { return min(d.y, d.z) < 0.3 ? 1e3 : box(vec2(around(p.x - d.x), p.y), d.yz, d.w); }
float other(vec2 p, vec4 d, float side) { // Of a stepper: the ends are round, the sides that touch are nearly straight
    if (aside.w > 0.0 && (p.x - d.x) * side < 0.0) d.w = min(d.w, melt * 0.6);
    return drop(p, d);
}
bool isArc() { return ring > 0.0 && tube.y < 2.0 * PI * ring - 0.5; }
vec2 place(vec2 p) { // Along and across the track
    vec2 q = p - origin;
    if (ring > 0.0) {
        float a = atan(q.x, -q.y); // From the top, clockwise
        if (isArc()) a -= 2.0 * PI - tube.y / ring * 0.5; // The opening is at the bottom, so the arc begins left of it
        return vec2((a < -2.0 * PI ? a + 4.0 * PI : a < 0.0 ? a + 2.0 * PI : a) * ring, length(q) - ring);
    }
    return upright > 0.5 ? vec2(-q.y, q.x) : q;
}
float poolField(vec2 q) {
    if (pool.z < 0.3 || pool.y - pool.x < 0.3) return 1e3;
    float half_ = (pool.y - pool.x) * 0.5, x = q.x - (pool.x + half_);
    float front = neckB.w > 0.0 ? pool.y : pool.x;
    if (ring > 0.0) { // A full ring closes on itself
        x = around(x);
        if (half_ >= PI * ring - 0.6) x *= 0.0;
    }
    float to = around(q.x - front), wide = pool.z;
    wide += pool.w * exp(-to * to / (pool.z * pool.z * 2.6));
    // Waves come from the front and die out on the way back
    float fade = smoothstep(0.0, pool.z, half_ - abs(x)) * exp(-abs(to) / (pool.z * 9.0));
    wide += wave.x * sin(to * 1.9 / max(pool.z, 1.0) * neckB.w + wave.y * 11.0) * fade * (q.y < 0.0 ? 1.0 : -0.7);
    if (cells > 0.5) { // Cells melt together, a waist is left between them
        float pitch = (tube.y - tube.x) / cells, at = abs(fract((q.x - tube.x) / pitch + 0.5) - 0.5) * pitch;
        wide -= 0.2 * pool.z * exp(-at * at / 3.0);
    }
    return box(vec2(x, q.y), vec2(half_, wide), min(wide, max(tube.w, 2.0)));
}
float neckField(vec2 q) {
    float way = around(neckB.x - neckA.x);
    return neckShape(around(q.x - neckA.x) * sign(way), q.y, abs(way), neckA, neckB);
}
float tubeField(vec2 q) {
    if (tube.z < 0.3) return 1e3;
    if (isArc()) return box(vec2(around(q.x - tube.y * 0.5), q.y), vec2(tube.y * 0.5, tube.z), tube.w);
    if (ring > 0.0) return abs(q.y) - tube.z;
    if (cells > 0.5) {
        float pitch = (tube.y - tube.x) / cells, i = clamp(floor((q.x - tube.x) / pitch), 0.0, cells - 1.0);
        return box(vec2(q.x - tube.x - (i + 0.5) * pitch, q.y), vec2(pitch * 0.5 - 1.2, tube.z), tube.w);
    }
    return box(vec2(q.x - (tube.x + tube.y) * 0.5, q.y), vec2((tube.y - tube.x) * 0.5, tube.z), tube.w);
}
// x: liquid, y: the whole glass, z: the first drop alone, w: the pool with its neck
vec4 field(vec2 p) {
    vec2 q = place(p);
    float body = poolField(q), one = drop(q - vec2(0.0, aside.x), lead), neck = neckField(q);
    float pooled = join(body, neck, min(3.0, 0.3 * max(pool.z, 1.0)));
    float liquid = join(pooled, one, mix(0.5, 5.0, mingle));
    float a = other(q - vec2(0.0, aside.y), dropA, 1.0), b = other(q - vec2(0.0, aside.z), dropB, -1.0);
    float others = join(a, b, melt);
    liquid = join(liquid, others, melt);
    if (aside.w > 0.0) { // A pulled part never leaves the tube: the tube stretches with it, there and only there
        float wall = tubeField(q);
        wall = join(wall, one - aside.w, give.x);
        wall = join(wall, a - aside.w, give.y);
        wall = join(wall, b - aside.w, give.z);
        return vec4(liquid, min(wall, liquid), one, pooled);
    }
    return vec4(liquid, join(tubeField(q), liquid, tube.z < 0.3 || give.w > 0.5 ? 0.0 : 7.0), one, pooled);
}
vec4 paintAt(float x) {
    if (hard > 0.5) return x < stops.y ? paints[0] : x < stops.z ? paints[1] : x < stops.w ? paints[2] : paints[3];
    vec4 c = mix(paints[0], paints[1], clamp((x - stops.x) / max(stops.y - stops.x, 0.01), 0.0, 1.0));
    c = mix(c, paints[2], clamp((x - stops.y) / max(stops.z - stops.y, 0.01), 0.0, 1.0));
    return mix(c, paints[3], clamp((x - stops.z) / max(stops.w - stops.z, 0.01), 0.0, 1.0));
}
vec3 behind(vec2 p) { return texture(under, clamp(p / size, 0.0, 1.0)).rgb; }
void main() {
    vec2 p = qt_TexCoord0 * size;
    vec4 f = field(p);
    if (give.w > 0.5) {
        vec2 at = place(p);
        vec4 ink = paintAt(at.x);
        if (aside.w > 0.0) ink = mix(paints[1], paints[0], smoothstep(1.0, -1.0, other(at - vec2(0.0, aside.y), dropA, 1.0) - other(at - vec2(0.0, aside.z), dropB, -1.0))); // Halves of a stepper
        float wet = clamp(0.5 - f.x, 0.0, 1.0);
        ink.rgb += (exp(min(f.x, 0.0) / 2.0) * 0.16 + 0.1) * wave.w * ink.a; // In motion light plays at its edge
        fragColor = min(glassColor * (1.0 - ink.a * wet) + ink * wet, vec4(1.0)) * clamp(0.5 - f.y, 0.0, 1.0) * qt_Opacity;
        return;
    }
    float low = field(p - vec2(0.0, 3.0)).y;
    vec4 shadow = shade * exp(-max(low, 0.0) * max(low, 0.0) / 60.0);
    float inside = clamp(0.5 - f.y, 0.0, 1.0);
    if (inside <= 0.0) { fragColor = shadow * qt_Opacity; return; }
    vec4 dx = field(p + vec2(0.7, 0.0)) - field(p - vec2(0.7, 0.0)), dy = field(p + vec2(0.0, 0.7)) - field(p - vec2(0.0, 0.7));
    vec2 q = place(p), n = normalize(vec2(dx.y, dy.y) + 1e-5), m = normalize(vec2(dx.x, dy.x) + 1e-5), o = normalize(vec2(dx.z, dy.z) + 1e-5);
    vec2 sun = normalize(vec2(-0.45, -1.0));
    float turned = 0.28 + 0.72 * max(dot(n, sun), 0.0) + 0.34 * max(-dot(n, sun), 0.0);

    // The empty glass
    float reach = clamp(tube.z, 5.0, 14.0), edge = clamp(1.0 + f.y / reach, 0.0, 1.0);
    vec3 c = behind(p - n * edge * edge * edge * reach * 0.55 * bending);
    c = c * (1.0 - glassColor.a) + glassColor.rgb;
    c *= 1.0 - 0.22 * exp(min(f.y, 0.0) / 3.0) * max(dot(n, sun), 0.0); // The hollow is darker under its upper edge
    float line = clamp(f.y + 1.5, 0.0, 1.0);

    // The liquid
    float wet = clamp(0.5 - f.x, 0.0, 1.0);
    if (wet > 0.0) {
        float thick = max(max(pool.z, lead.z), max(min(dropA.y, dropA.z) * 0.8, 4.0)), rim = clamp(1.0 + f.x / thick, 0.0, 1.0);
        float bend = rim * rim * rim * thick * 0.8 * bending;
        bool plate = aside.w > 0.0 && dropA.z < 0.3; // Of a picker: the drop and its rest are one piece of the same glass
        float isLead = plate ? 1.0 : f.z > 5e2 ? 0.0 : mix(smoothstep(0.7, -0.7, f.z), smoothstep(-7.0, 3.0, f.w - f.z), mingle);
        vec4 ink = f.w > 5e2 ? dropColor : paintAt(q.x);
        if (dropA.z > 0.3 || dropB.z > 0.3) ink = mix(ink, dropColor, smoothstep(-5.0, 5.0, f.w - min(drop(q, dropA), drop(q, dropB))));
        vec4 milk = leadColor * mix(1.0, 0.16, clear * (1.0 - 0.0 * mingle));
        // A clear drop shows the pool under it, drawn smaller
        vec3 seen = behind(p - m * bend);
        vec3 pigment = seen * (1.0 - ink.a) + ink.rgb;
        // Deeper in the middle, light gathers at the lower edge
        float down = dot(m, -sun);
        pigment *= 1.0 - 0.10 * (1.0 - rim);
        pigment += rim * rim * max(down, 0.0) * 0.20 + rim * rim * max(-down, 0.0) * 0.06;
        float ripple = sin(q.x * 0.24 - wave.y * 8.0) + sin(q.x * 0.13 + q.y * 0.3 + wave.y * 5.0);
        pigment += wave.w * 0.10 * smoothstep(0.5, 1.9, ripple);
        vec3 ground = seen;
        if (isLead > 0.001 && f.w < 5e2 && !plate) {
            float back = poolField(vec2(q.x + around(q.x - lead.x) * 0.12, q.y * 1.12));
            ground = mix(c, pigment, smoothstep(1.2, -1.2, back));
        }
        vec3 pearl = ground * (1.0 - milk.a) + milk.rgb;
        pearl *= 1.0 - 0.07 * smoothstep(0.0, 1.0, dot(m, vec2(0.0, 1.0)) * rim) * (1.0 - clear);
        vec3 liquid = mix(pigment, pearl, isLead);
        float shine = 0.25 + 0.75 * max(dot(m, sun), 0.0) + 0.4 * max(-dot(m, sun), 0.0);
        liquid = mix(liquid, vec3(1.0), clamp((clamp(f.x + 1.6, 0.0, 1.0) + exp(f.x / 3.5) * 0.18) * shine * mix(0.62, 0.8, dark) * gleam, 0.0, 1.0));
        if (f.z < 0.6 && mingle < 0.99) { // The drop keeps its own edge inside the pool
            float mark = clamp(1.0 - abs(f.z + 0.6), 0.0, 1.0) * (1.0 - mingle);
            liquid = mix(liquid, vec3(1.0), mark * (0.35 + 0.5 * max(dot(o, sun), 0.0)));
        }
        float halo = f.z > 0.0 && f.z < 6.0 ? (1.0 - f.z / 6.0) * (1.0 - mingle) : 0.0;
        liquid *= 1.0 - 0.22 * halo * halo;
        if (wave.z > -0.3 && wave.z < 1.3) { // A glint runs over a full pool
            float g = (q.x + q.y * 0.5 - mix(pool.x, pool.y, wave.z)) / (thick * 1.6);
            liquid += exp(-g * g) * 0.55;
        }
        c = mix(c, liquid, wet);
    }
    c = mix(c, vec3(1.0), clamp((line + exp(f.y / 4.0) * 0.12) * turned * mix(0.7, 0.42, dark) * gleam, 0.0, 1.0) * (1.0 - wet * 0.55));
    vec2 to = p - pointer.xy;
    c += pointer.w * exp(-dot(to, to) / max(pointer.z * pointer.z, 1.0)) * (0.16 + 0.4 * line);
    fragColor = (vec4(clamp(c, 0.0, 1.0), 1.0) * inside + shadow * (1.0 - inside)) * qt_Opacity;
}
