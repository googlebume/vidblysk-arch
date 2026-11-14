#version 440
#extension GL_GOOGLE_include_directive : require
// Liquid glass: a thick plate over `sharp`. In the middle it is blurred and a little magnified, at the rim it bends the picture.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    float bend;      // px, how far the edge reaches into the picture
    float rim;       // Strength of the edge light
    float dark;
    float cap;       // Brightest that is let through in the dark theme
    float crisp;     // How sharp the rim shows the picture
    float glow;      // Pointer
    float joints;    // Neighbours it flows into, see SLiquidBridge.qml
    float pad;       // Room around the item while a button pulls its outline, see hull.glsl
    vec4 bulgeA;
    vec4 bulgeB;
    vec4 bulgeInfo;
    vec2 size;       // With the room
    vec2 point;
    vec2 tilt;       // Of a press, -1…1
    vec4 tint;       // Premultiplied
    vec4 veil;       // Premultiplied. Body of large glass
    mat4 boxesA;
    mat4 boxesB;
    mat4 boxesC;
    mat4 infosA;
    mat4 infosB;
    mat4 infosC;
    mat4 colorsA;
    mat4 colorsB;
    mat4 colorsC;
};
layout(binding = 1) uniform sampler2D under;
layout(binding = 2) uniform sampler2D sharp;
#include "glassOptics.glsl"
#include "liquidJoin.glsl"
#include "hull.glsl"
float plate(vec2 p) { vec2 h = size * 0.5 - pad; return hullAt(p, vec4(h, h), radius, bulgeA, bulgeB, bulgeInfo); }
float field(vec2 p, out vec4 color) {
    float own = plate(p), d = own, w = exp(-max(own, -4.0) / 7.0), total = w;
    color = tint * w;
    for (int i = 0; i < 12; i++) {
        if (float(i) >= joints) break;
        vec4 b = pick(i, boxesA, boxesB, boxesC), info = pick(i, infosA, infosB, infosC), c = pick(i, colorsA, colorsB, colorsC);
        float other = roundBox(p, b, info.w);
        d = min(d, min(own, other) - gain(p, own, other, b, info, size.y * 0.5 - pad));
        float near = exp(-max(other, -4.0) / 7.0) * smoothstep(0.0, 6.0, info.z); // Colors flow as well
        color += vec4(c.rgb * c.a, c.a) * near;
        total += near;
    }
    color /= total;
    return d;
}
void main() {
    vec2 p = qt_TexCoord0 * size - pad, middle = size * 0.5 - pad;
    float own = plate(p), inside = clamp(0.5 - own, 0.0, 1.0);
    if (inside <= 0.0) { fragColor = vec4(0.0); return; }
    vec4 color, unused;
    float d = field(p, color);
    vec2 n = normalize(vec2(field(p + vec2(0.7, 0.0), unused) - field(p - vec2(0.7, 0.0), unused),
                            field(p + vec2(0.0, 0.7), unused) - field(p - vec2(0.0, 0.7), unused)) + 1e-5);
    float half_ = min(middle.x, middle.y), deep = clamp(half_ * 0.72, 5.0, 20.0), x = rimOf(d, deep);
    vec2 zoom = (p - middle) * min(0.07, 5.0 / max(middle.x, middle.y));
    vec2 at = clamp((p - n * lensOf(x) * min(bend, half_ * 1.7) - zoom * (1.0 - x) + tilt * 4.0 * (1.0 - x) + pad) / size, 0.002, 0.998);
    vec3 raw = mix(texture(under, at).rgb, texture(sharp, at).rgb, crisp * smoothstep(0.3, 0.95, x));
    vec3 c = adapt(raw, dark, cap);
    c = c * (1.0 - veil.a) + veil.rgb;
    c = stain(c, raw, color);
    float reach = clamp(half_ * 1.1, 34.0, 150.0);
    c = shine(c, raw, d, n, deep, rim, dark, p - point, reach, glow, tilt);
    fragColor = vec4(c, 1.0) * inside * qt_Opacity;
}
