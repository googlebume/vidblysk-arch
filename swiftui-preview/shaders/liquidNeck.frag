#version 440
#extension GL_GOOGLE_include_directive : require
// The neck of liquidBridge.frag between pieces of glass: the same body, light and picture below as in glassPlate.frag,
// so the pressed control, the neck and the neighbours look like one drop.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float amount;
    float dark;
    float radius;
    float bend;
    float rim;
    float cap;
    float joints;
    vec2 size;
    vec2 light;  // Pointer
    vec4 box;    // The pressed control: center, half size
    vec4 color;  // Premultiplied
    vec4 veil;
    mat4 boxesA;
    mat4 boxesB;
    mat4 boxesC;
    mat4 infosA;
    mat4 infosB;
    mat4 infosC;
    mat4 colorsA;
    mat4 colorsB;
    mat4 colorsC;
    vec4 tone;   // Color of the action, as in liquidBridge.frag
};
layout(binding = 1) uniform sampler2D under;
layout(binding = 2) uniform sampler2D sharp;
#include "glassOptics.glsl"
#include "liquidJoin.glsl"
float field(vec2 p, out float own, out float near, out float tall, out vec4 tint) {
    own = roundBox(p, box, radius);
    float d = own, w = exp(-max(own, -4.0) / 7.0), total = w;
    near = 1e3; tall = 10.0;
    tint = color * w;
    for (int i = 0; i < 12; i++) {
        if (float(i) >= joints) break;
        vec4 b = pick(i, boxesA, boxesB, boxesC), info = pick(i, infosA, infosB, infosC), c = pick(i, colorsA, colorsB, colorsC);
        float other = roundBox(p, b, info.w);
        d = min(d, min(own, other) - gain(p, own, other, b, info, box.w));
        if (other < near) { near = other; tall = min(b.z, b.w); }
        float e = exp(-max(other, -4.0) / 7.0) * smoothstep(0.0, 6.0, info.z);
        tint += vec4(c.rgb * c.a, c.a) * e;
        total += e;
    }
    tint /= total;
    return d;
}
void main() {
    vec2 p = qt_TexCoord0 * size;
    float own, near, tall, a, b, c0;
    vec4 tint, unused;
    float d = field(p, own, near, tall, tint);
    float mask = clamp(0.5 - d, 0.0, 1.0) * clamp((own + 3.4) * 0.6, 0.0, 1.0) * clamp((near + 3.4) * 0.6, 0.0, 1.0) * smoothstep(0.02, 0.3, min(own, near) - d);
    if (mask <= 0.0) { fragColor = vec4(0.0); return; }
    vec2 n = normalize(vec2(field(p + vec2(0.7, 0.0), a, b, c0, unused) - field(p - vec2(0.7, 0.0), a, b, c0, unused),
                            field(p + vec2(0.0, 0.7), a, b, c0, unused) - field(p - vec2(0.0, 0.7), a, b, c0, unused)) + 1e-5);
    float across = smoothstep(0.0, 1.0, max(own, 0.0) / max(max(own, 0.0) + max(near, 0.0), 0.001));
    float half_ = mix(min(box.z, box.w), tall, across), deep = clamp(half_ * 0.72, 5.0, 20.0), x = rimOf(d, deep);
    vec2 at = clamp((p - n * lensOf(x) * min(bend, half_ * 1.7)) / size, 0.002, 0.998);
    vec3 raw = mix(texture(under, at).rgb, texture(sharp, at).rgb, 0.75 * smoothstep(0.3, 0.95, x));
    vec3 c = adapt(raw, dark, cap);
    c = c * (1.0 - veil.a) + veil.rgb;
    c = stain(c, raw, tint);
    c = shine(c, raw, d, n, deep, rim, dark, p - light, clamp(half_ * 1.1, 34.0, 150.0), amount, vec2(0.0));
    // The light of the press runs over from the pressed one and fades towards the neighbour
    float reach = max(half_ * 2.2, 26.0);
    vec2 away = p - light;
    c = mix(c, vec3(1.0), clamp(exp(-dot(away, away) / (reach * reach)) * mix(0.34, 0.22, dark) * amount * (1.0 - across) * (1.0 - mix(0.45, 0.8, dark) * step(0.001, tone.a)), 0.0, 1.0));
    c = mix(c, tone.rgb / max(tone.a, 0.001), tone.a * amount * (1.0 - across) * (0.28 + 0.34 * exp(-dot(away, away) / (reach * reach))));
    fragColor = vec4(c, 1.0) * mask * qt_Opacity;
}
