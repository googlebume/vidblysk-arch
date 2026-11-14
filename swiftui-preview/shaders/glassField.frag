#version 440
#extension GL_GOOGLE_include_directive : require
// Up to 16 pieces of glass drawn as one body. Near each other they flow together like drops: a smooth minimum of the
// distances. Every piece may be stretched, squashed and may wobble. Used by SGlassField.qml.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float count;
    float melt;      // px, how early they start to flow together
    float bend;
    float rim;
    float dark;
    float cap;
    float crisp;
    float solid;     // 1: no picture below
    float fill;      // Opacity of the solid body
    float glow;
    float deepness;  // Size of the shadow, px
    float tip;       // Length of an arrow, 0: none
    vec2 size;
    vec2 point;
    vec4 veil;       // Premultiplied, as all colors
    vec4 plain;      // Body of the solid variant
    vec4 outline;    // Its border
    vec4 light;      // Press: x, y, reach, strength
    vec4 shade;
    vec4 arrow;      // Its foot on an edge: x, y. Direction: z, w
    mat4 boxesA;     // Columns: center, half size
    mat4 boxesB;
    mat4 boxesC;
    mat4 boxesD;
    mat4 colorsA;    // Tint, premultiplied
    mat4 colorsB;
    mat4 colorsC;
    mat4 colorsD;
    mat4 infosA;     // Radius, stickiness
    mat4 infosB;
    mat4 infosC;
    mat4 infosD;
    mat4 flowsA;     // Strain x, y: (cos 2a, sin 2a) * amount, keeps the area. Wobble with three waves: z, w, px
    mat4 flowsB;
    mat4 flowsC;
    mat4 flowsD;
};
layout(binding = 1) uniform sampler2D under;
layout(binding = 2) uniform sampler2D sharp;
#include "glassOptics.glsl"
vec4 pick(int i, mat4 a, mat4 b, mat4 c, mat4 d) { return i < 4 ? a[i] : i < 8 ? b[i - 4] : i < 12 ? c[i - 8] : d[i - 12]; }
vec3 piece(vec2 p, vec4 b, float r, vec4 flow) { // Distance and its direction, smooth inside too
    r = min(r, min(b.z, b.w));
    vec2 to = p - b.xy, at = to;
    to = (to - vec2(flow.x * to.x + flow.y * to.y, flow.y * to.x - flow.x * to.y)) / (1.0 - dot(flow.xy, flow.xy));
    vec2 q = abs(to) - b.zw + r;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    if (abs(flow.z) + abs(flow.w) > 0.01) {
        float a = atan(at.y / b.w, at.x / b.z) * 3.0;
        d -= (flow.z * cos(a) + flow.w * sin(a)) * smoothstep(0.2, 0.9, length(at / b.zw));
    }
    vec2 side = to / (abs(to) + 1.5);
    vec2 n = max(q.x, q.y) > 0.0 ? max(q, 0.0) + 1e-4 : exp((q - max(q.x, q.y)) / 5.0);
    return vec3(d, side * normalize(n));
}
float field(vec2 p, out vec4 color, out float tall) {
    float d = 1e4, total = 0.0, stick = 1.0;
    vec2 n = vec2(0.0);
    color = vec4(0.0); tall = 0.0;
    for (int i = 0; i < 16; i++) {
        if (float(i) >= count) break;
        vec4 b = pick(i, boxesA, boxesB, boxesC, boxesD), info = pick(i, infosA, infosB, infosC, infosD);
        if (min(b.z, b.w) <= 0.5) continue;
        vec3 one = piece(p, b, info.x, pick(i, flowsA, flowsB, flowsC, flowsD));
        // Only surfaces that face each other are joined. Without this two shapes at one place would swell
        float k = melt * 0.5 * (stick + info.y) * clamp(0.5 - 0.5 * dot(n, one.yz), 0.0, 1.0) + 0.001;
        float h = d > 5e3 ? 0.0 : max(k - abs(d - one.x), 0.0) / k;
        float nearer = clamp(0.5 + 0.5 * (d - one.x) / max(k, 1.0), 0.0, 1.0);
        n = d > 5e3 ? one.yz : mix(n, one.yz, nearer);
        stick = d > 5e3 ? info.y : mix(stick, info.y, nearer);
        d = min(d, one.x) - h * h * k * 0.25;
        float w = exp(-max(one.x, -4.0) / 7.0);
        color += pick(i, colorsA, colorsB, colorsC, colorsD) * w;
        tall += min(b.z, b.w) * w;
        total += w;
    }
    color /= max(total, 1e-6);
    tall /= max(total, 1e-6);
    if (tip > 0.5) {
        vec2 to = p - arrow.xy;
        float along = dot(to, arrow.zw), across = abs(to.x * arrow.w - to.y * arrow.z), w = tip * 1.05;
        float t = max((sqrt(across * across + 5.0) - w * (1.0 - along / tip)) * 0.69, -along - 8.0);
        float k = 7.0, m = max(k - abs(d - t), 0.0) / k;
        d = min(d, t) - m * m * k * 0.25;
    }
    return d;
}
void main() {
    vec2 p = qt_TexCoord0 * size;
    vec4 tint, u0;
    float tall, u1, d = field(p, tint, tall);
    if (d > deepness * 2.2 + 8.0) { fragColor = vec4(0.0); return; }
    if (solid >= 1.0 && d < -4.0 && light.w <= 0.0) { // Most of a solid body is even: no edge, no shadow, no light
        fragColor = vec4(plain.rgb * (1.0 - tint.a) + tint.rgb, 1.0) * fill * qt_Opacity;
        return;
    }
    float drop = max(field(p - vec2(0.0, deepness * 0.4), u0, u1), 0.0);
    vec4 shadow = shade * exp(-drop * drop / (deepness * deepness));
    if (d > 0.5) { fragColor = shadow * qt_Opacity; return; }
    vec2 slope = vec2(field(p + vec2(0.8, 0.0), u0, u1) - d, field(p + vec2(0.0, 0.8), u0, u1) - d) / 0.8;
    d /= clamp(length(slope), 0.6, 1.6); // A stretched piece keeps an even edge
    float inside = clamp(0.5 - d, 0.0, 1.0);
    vec2 n = normalize(slope + 1e-5);
    float deep = clamp(tall * 0.72, 5.0, 20.0), x = rimOf(d, deep);
    vec2 at = clamp((p - n * lensOf(x) * min(bend, tall * 1.7)) / size, 0.002, 0.998);
    vec3 raw = mix(texture(under, at).rgb, texture(sharp, at).rgb, crisp * smoothstep(0.3, 0.95, x));
    vec3 c = adapt(raw, dark, cap);
    c = c * (1.0 - veil.a) + veil.rgb;
    c = stain(c, raw, tint);
    c = shine(c, raw, d, n, deep, rim, dark, p - point, clamp(tall * 1.1, 34.0, 150.0), glow, vec2(0.0));
    float body = 1.0;
    if (solid > 0.0) {
        vec3 even = plain.rgb * (1.0 - tint.a) + tint.rgb;
        float line = clamp(d + 1.5, 0.0, 1.0) * outline.a;
        even = (even * fill * (1.0 - line) + outline.rgb / max(outline.a, 0.001) * line) / max(mix(fill, 1.0, line), 0.001); // The line lies on the fill
        c = mix(c, even, solid);
        body = mix(1.0, mix(fill, 1.0, line), solid);
    }
    vec2 to = p - light.xy;
    float press = light.w * exp(-dot(to, to) / max(light.z * light.z, 1.0));
    c = mix(c, vec3(1.0), clamp(press * (0.3 + 0.6 * clamp(d + 1.6, 0.0, 1.0)), 0.0, 1.0));
    fragColor = (vec4(c, 1.0) * body * inside + shadow * (1.0 - inside)) * qt_Opacity;
}
