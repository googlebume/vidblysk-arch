#version 440
#extension GL_GOOGLE_include_directive : require
// Thumb of a slider or a switch, calm. glass = 0: a white capsule, 1: a lens over the track.
// The track is computed, not captured, so there is no offscreen texture.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float pad;       // Room for the shadow around the capsule
    float glass;
    float dark;
    float trackHeight;
    float fillX;     // Where the filled part of the track ends, from the center of the knob
    vec2 size;
    vec4 fillColor;
    vec4 trackColor;
    vec4 baseColor;  // What is behind the track
    float body;      // See liquidThumb.glsl
    float upright;   // 1: the track goes up
    float bending;   // Theme.glassBend: 0 is flat glass, 1 the lens of the kit
    float gleam;     // Theme.glassRim: light of the edge
};
#include "liquidThumb.glsl"
vec2 along(vec2 p) { return upright > 0.5 ? vec2(-p.y, p.x) : p; }
vec2 screen(vec2 a) { return upright > 0.5 ? vec2(a.y, -a.x) : a; }
vec3 behind(vec2 s) {
    vec4 c = mix(fillColor, trackColor, smoothstep(-2.5, 2.5, s.x - fillX));
    float inTrack = smoothstep(-0.9, 0.9, trackHeight * 0.5 - abs(s.y));
    return mix(baseColor.rgb, c.rgb, c.a * inTrack);
}
void main() {
    vec2 p = along(qt_TexCoord0 * size - size * 0.5);
    vec2 h = abs(along(size * 0.5)) - pad;
    float r = min(h.x, h.y);
    float d = capsule(p, h);
    vec2 n = capsuleSlope(p, h);
    float inside = clamp(0.5 - d, 0.0, 1.0);
    float edge = clamp(1.0 + d / (r * 0.75), 0.0, 1.0); // 0 in the middle, 1 at the rim
    Lens l = lensAt(p, h, d, n, edge, body, trackHeight, 0.0, bending);
    vec3 lens = behind(l.seen);
    float up = clamp(0.5 - screen(p).y / (size.y * 0.5 - pad) * 0.5, 0.0, 1.0); // 1 at the top
    lens = mix(lens, vec3(1.0), 0.08 + 0.10 * (1.0 - dark) + 0.30 * l.full * up * up + 0.10 * l.full);

    float facing = dot(n, along(normalize(vec2(-0.45, -1.0))));
    float line = smoothstep(-2.4, -0.6, d);
    float light = line * (0.25 + 0.75 * max(facing, 0.0) + 0.5 * max(-facing, 0.0)) + 0.35 * edge * edge * max(facing, 0.0);
    lens = mix(lens, vec3(1.0), clamp(light * gleam, 0.0, 1.0));
    lens *= 1.0 - 0.16 * smoothstep(0.55, 1.0, edge) * (1.0 - line) * (1.0 - max(facing, 0.0));

    vec3 solid = vec3(1.0) - 0.05 * smoothstep(0.2, 1.0, screen(p).y / r);
    vec3 body_ = mix(solid, lens, glass);

    float drop = capsule(p - along(vec2(0.0, 1.0 + glass * 1.5)), h);
    float t = clamp(1.0 - drop / (pad - 2.5), 0.0, 1.0);
    float shadow = t * t * mix(0.2, 0.3, glass);
    float outline = 0.12 * clamp(1.0 - abs(d), 0.0, 1.0) * (1.0 - glass * 0.5);
    fragColor = vec4(body_ * inside * (1.0 - outline), inside + shadow * (1.0 - inside)) * qt_Opacity;
}
