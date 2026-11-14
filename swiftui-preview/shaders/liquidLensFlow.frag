#version 440
#extension GL_GOOGLE_include_directive : require
// Thumb of a slider or a switch. glass = 0: a white capsule, 1: a lens over the track.
// Used while the thumb is held with the full liquid glass, see SLiquidKnob.qml. Everything around the track is the real
// picture under the lens: text, lines, neighbours. The track itself is computed, because its fill flows.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float pad;       // Room for the shadow around the capsule
    float glass;
    float dark;
    float trackHeight;
    float body;      // See liquidThumb.glsl
    float upright;   // 1: the track goes up
    vec2 size;
    vec4 fillColor;  // Colors come premultiplied
    vec4 trackColor;
    vec4 baseColor;  // What is behind the track
    float speed;     // Of the knob, -1 to 1, a little more when it springs back
    float slosh;     // How far the fill has run ahead of the knob, px
    float time;
    float life;      // 0: at rest, 1: everything plays
    float place;     // Center of the knob, from the start of the track
    float trackLength;
    vec2 seen;       // Size of the picture under the lens
    // The liquid, along the track: the pool, the drop that is carried under the thumb and the neck between them
    vec4 pool;       // from, to, half width
    vec4 blob;       // center, half length, half width, corner
    vec4 neckA;      // As in liquidTrack.frag
    vec4 neckB;
    vec4 scene;      // Of `under`: where there is a picture, x0 y0 x1 y1 from 0 to 1
    float bending;   // Theme.glassBend: 0 is flat glass, 1 the lens of the kit
    float gleam;     // Theme.glassRim: light of the edge
};
layout(binding = 1) uniform sampler2D under;
#include "liquidThumb.glsl"
#include "glassOptics.glsl"
vec2 along(vec2 p) { return upright > 0.5 ? vec2(-p.y, p.x) : p; }
vec2 screen(vec2 a) { return upright > 0.5 ? vec2(a.y, -a.x) : a; }
float join(float a, float b, float k) {
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}
float oval(vec2 p, vec2 h) { // Stays round however the lens stretches it, a capsule would look like a box
    p = abs(p) + 1e-3;
    float k = length(p / h);
    return k * (k - 1.0) / length(p / (h * h));
}
vec2 liquid(vec2 q) { // x: all of it, y: only the drop with its neck, which may be thicker than a thin track
    // The pool wets the walls: no dark line between it and the edge of the track
    vec2 ends = vec2(pool.x - (pool.x < 2.0 ? 9.0 : 0.0), pool.y + (pool.y > trackLength - 2.0 ? 9.0 : 0.0));
    float wide = pool.z + (pool.z > trackHeight * 0.5 - 2.0 ? 2.5 : 0.0);
    float a = pool.z < 0.3 || pool.y - pool.x < 0.3 ? 1e3 : capsule(q - vec2((ends.x + ends.y) * 0.5, 0.0), vec2((ends.y - ends.x) * 0.5, wide));
    float b = min(blob.y, blob.z) < 0.3 ? 1e3 : oval(q - vec2(blob.x, 0.0), blob.yz);
    float way = neckB.x - neckA.x, loose = join(neckShape((q.x - neckA.x) * sign(way), q.y, abs(way), neckA, neckB), b, min(5.0, 0.35 * max(min(blob.y, blob.z), 1.0))); // Soft joints swell where both are nearly the same: less for small ones
    return vec2(join(a, loose, min(3.0, 0.3 * max(pool.z, 1.0))), loose);
}
vec4 around(vec2 g) { return texture(under, clamp(screen(g) / seen + 0.5, scene.xy, scene.zw)); }
// The fill is a liquid: its end lags, leans and ripples, and the ends of the track show through
vec4 behind(vec2 s, vec2 g, float blur) { // g: the place outside that the rim shows, blur: half of the width of an edge, px. a: how much is track
    float rush = min(abs(speed), 1.0), half_ = trackHeight * 0.5;
    float y = s.y / max(max(half_, blob.z), 1.0);
    float swell = sin(s.x * 0.28 - time * 7.0 + place * 0.12) * (0.25 * life + 1.1 * rush);
    float d = capsule(s - vec2(trackLength * 0.5 - place, 0.0), vec2(trackLength, trackHeight + swell) * 0.5);
    // The front of the fill leans and ripples. The drop is small: this would fold it, and all of the slosh would throw it to the rim
    float loose = min(blob.y, blob.z) < 0.3 ? 1.0 : smoothstep(0.0, 26.0, abs(s.x + place - slosh * 0.3 - blob.x) - blob.y);
    float shift = slosh * mix(0.3, 1.0, loose) + loose * (sin(y * 2.2 + time * 9.0) * (0.4 * life + 0.8 * rush) - 0.2 * slosh * min(y * y, 2.0));
    vec2 both = liquid(vec2(s.x + place - shift, s.y));
    float f = both.x;
    float soft = mix(0.7, 1.4, rush), wet = smoothstep(soft, -soft, f);
    // Light gathered by the waves, it runs through the fill
    float wave = sin(s.x * 0.21 + s.y * 0.16 - time * 3.1 + place * 0.07) + sin(s.x * 0.13 - s.y * 0.23 + time * 2.3 - place * 0.11);
    // The real track would peek out from under the bent one: next to it, what is above or below it is shown
    float own = capsule(g - vec2(trackLength * 0.5 - place, 0.0), vec2(trackLength, trackHeight) * 0.5);
    float hide = smoothstep(2.5, 0.5, own), lower = smoothstep(-half_, half_, g.y); // Both sides run into each other, without a seam
    vec4 real = mix(around(vec2(g.x, mix(g.y, -half_ - 2.5, hide))), around(vec2(g.x, mix(g.y, half_ + 2.5, hide))), hide > 0.0 ? lower : 0.0);
    vec3 ground = real.rgb + baseColor.rgb * (1.0 - real.a);
    vec3 fill = ground * (1.0 - fillColor.a) + fillColor.rgb;
    float brim = step(3.0, half_) * smoothstep(-3.0, -0.5, f) * (1.0 - smoothstep(-2.0, 0.5, d)); // The edge of the liquid inside the track holds light
    fill = mix(fill, vec3(1.0), 0.30 * brim);
    vec3 paint = mix(ground * (1.0 - trackColor.a) + trackColor.rgb, fill, wet);
    vec3 lit = paint + (0.07 * life + 0.08 * rush) * smoothstep(0.5, 1.9, wave) - 0.05 * life * smoothstep(0.4, 1.9, -wave);
    float inTrack = smoothstep(blur, -blur, min(d, both.y));
    return vec4(mix(ground, lit, inTrack), inTrack);
}
void main() {
    vec2 p = along(qt_TexCoord0 * size - size * 0.5);
    vec2 h = abs(along(size * 0.5)) - pad;
    float r = min(h.x, h.y);
    float d = capsule(p, h);
    vec2 n = capsuleSlope(p, h);
    float inside = clamp(0.5 - d, 0.0, 1.0);
    float edge = clamp(1.0 + d / (r * 0.75), 0.0, 1.0); // 0 in the middle, 1 at the rim
    Lens l = lensAt(p, h, d, n, edge, body, trackHeight, speed, bending);
    float side = p.x / h.x, bow = p.y / h.y, rush = min(abs(speed), 1.0), ahead = clamp(side * 1.3, -1.0, 1.0) * clamp(speed, -1.2, 1.2);
    // The lens gathers a wider strip than it covers, so what is next to it shows inside, as tall as it is and bent into an arc.
    // At the rim the picture turns over, as in every thick glass of the kit
    float rim = rimOf(d, r * 0.5);
    vec2 g = p + vec2(side * (19.0 + 9.0 * ahead) - side * abs(side) * bow * bow * 11.0, -p.y * 0.14) + n * edge * edge * edge * 5.0 - n * lensOf(rim) * r * 0.9;
    g = mix(p, g, bending);
    vec4 back = behind(l.seen, g, max(0.9 * l.across, 0.12));
    vec3 lens = back.rgb;
    float up = clamp(0.5 - screen(p).y / (size.y * 0.5 - pad) * 0.5, 0.0, 1.0); // 1 at the top
    lens = mix(lens, vec3(1.0), 0.08 + 0.10 * (1.0 - dark) + 0.30 * l.full * up * up + 0.10 * l.full);

    // The light slides along the rim as the knob moves
    float turn = 0.9 * speed + 0.35 * life * sin(place * 0.045 + time * 1.3);
    float facing = dot(n, along(normalize(vec2(-0.45 - turn, -1.0))));
    float line = smoothstep(-2.4, -0.6, d);
    float light = line * (0.25 + 0.75 * max(facing, 0.0) + 0.5 * max(-facing, 0.0)) + 0.35 * edge * edge * max(facing, 0.0);
    lens = mix(lens, vec3(1.0), clamp(light * gleam, 0.0, 1.0));
    lens *= 1.0 - mix(0.24, 0.16, dark) * smoothstep(0.55, 1.0, edge) * (1.0 - line) * (1.0 - max(facing, 0.0));
    // Around the track it is the glass of the kit: soft inner reflection, light in the color of the scene
    lens = mix(lens, shine(lens, back.rgb, d, screen(n), clamp(r * 0.7, 5.0, 20.0), 0.6 * gleam, dark, vec2(0.0), 1.0, 0.0, vec2(-turn, 0.0)), 1.0 - back.a);

    // The light gathers at the end in front, and a glint crosses the lens
    float front = max(n.x * speed, 0.0);
    float glint = (p.x + p.y * 0.6) / h.x - 1.7 * sin(place * 0.035 + time * 1.1);
    lens += edge * edge * (1.0 - 0.6 * line) * (0.05 * life + 0.22 * front)
        + exp(-glint * glint * 14.0) * (0.09 * life + 0.10 * rush) * (1.0 - edge * 0.5);
    lens = clamp(lens, 0.0, 1.0);

    vec3 solid = vec3(1.0) - 0.05 * smoothstep(0.2, 1.0, screen(p).y / r);
    vec3 body_ = mix(solid, lens, glass);

    float drop = capsule(p - along(vec2(0.0, 1.0 + glass * 1.5)), h);
    float t = clamp(1.0 - drop / (pad - 2.5), 0.0, 1.0);
    float shadow = t * t * mix(0.2, 0.3, glass);
    float outline = 0.12 * clamp(1.0 - abs(d), 0.0, 1.0) * (1.0 - glass * 0.5);
    fragColor = vec4(body_ * inside * (1.0 - outline), inside + shadow * (1.0 - inside)) * qt_Opacity;
}
