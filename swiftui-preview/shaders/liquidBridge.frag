#version 440
// Neck of water between a pressed control and all the glass next to it: the smooth union of their shapes, without
// the shapes. glassRim.frag and liquidPress.frag leave out their edges inside the union, so all have one common outline.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float amount;
    float dark;
    float radius;
    float strength; // Of the still edge light, as in GlassRim.qml
    float lap;      // px, how far it goes under the edges of both
    float lens;     // 1: the pressed one is a lens, it has its own edge
    vec2 size;
    vec2 light;  // Pointer
    vec4 box;    // The pressed control: center, half size
    vec4 color;
    float joints;  // Neighbours, 12 at most
    mat4 boxesA;   // Center, half size
    mat4 boxesB;
    mat4 boxesC;
    mat4 infosA;   // Focus, thickness, radius
    mat4 infosB;
    mat4 infosC;
    mat4 colorsA;
    mat4 colorsB;
    mat4 colorsC;
    vec4 tone;     // Color of the action, premultiplied. It runs into the neck and ends at the neighbour
};
float shape(vec2 p, vec4 b, float r) {
    r = min(r, min(b.z, b.w));
    vec2 q = abs(p - b.xy) - b.zw + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float neck(vec2 p, float own, vec4 b, vec4 info, out float other) {
    if (b.z <= 0.0) { other = 1e3; return 1e3; }
    other = shape(p, b, info.w);
    float m = min(box.w, b.w), reach = clamp(m * 1.7, 16.0, 44.0);
    vec2 to = p - info.xy;
    float k = info.z * exp(-dot(to, to) / (reach * reach));
    float h = max(k - abs(own - other), 0.0) / max(k, 0.001);
    return min(own, other) - h * h * k * 0.25;
}
vec4 pick(int i, mat4 a, mat4 b, mat4 c) { return i < 4 ? a[i] : i < 8 ? b[i - 4] : c[i - 8]; }
float field(vec2 p, out float own, out float near, out vec4 to) {
    own = shape(p, box, radius);
    float d = 1e3;
    near = 1e3;
    to = vec4(0.0);
    for (int i = 0; i < 12; i++) {
        if (float(i) >= joints) break;
        float other;
        d = min(d, neck(p, own, pick(i, boxesA, boxesB, boxesC), pick(i, infosA, infosB, infosC), other));
        if (other < near) {
            near = other;
            to = pick(i, colorsA, colorsB, colorsC);
        }
    }
    return d;
}
void main() {
    vec2 p = qt_TexCoord0 * size;
    float own, near, a, b;
    vec4 to, unused;
    float d = field(p, own, near, to);
    // Goes a little under the edges of both, or a dark seam would show
    float mask = clamp(0.5 - d, 0.0, 1.0) * clamp(own + lap, 0.0, 1.0) * clamp(near + lap, 0.0, 1.0)
        * smoothstep(0.05, 0.7, min(own, near) - d); // Only where the two really flow together
    if (mask <= 0.0) { fragColor = vec4(0.0); return; }
    vec2 n = vec2(field(p + vec2(0.7, 0.0), a, b, unused) - field(p - vec2(0.7, 0.0), a, b, unused),
                  field(p + vec2(0.0, 0.7), a, b, unused) - field(p - vec2(0.0, 0.7), a, b, unused));
    n = normalize(n + 1e-5);
    float across = smoothstep(0.0, 1.0, max(own, 0.0) / max(max(own, 0.0) + max(near, 0.0), 0.001)); // 0 at the pressed one
    vec4 tint = mix(vec4(color.rgb * color.a, color.a), vec4(to.rgb * to.a, to.a), across); // Premultiplied
    // The light of the press runs over into the neck and ends at the neighbour, the edge goes from one edge light to the other
    float reach = max(min(box.z, box.w) * 2.2, 26.0);
    vec2 away = p - light;
    float glow = exp(-dot(away, away) / (reach * reach)) * mix(0.42, 0.26, dark) * amount * (1.0 - across) * (1.0 - lens) * (1.0 - mix(0.45, 0.8, dark) * step(0.001, tone.a));
    float facing = dot(n, normalize(vec2(-0.45, -1.0)));
    float still = (0.28 + 0.72 * max(facing, 0.0) + 0.34 * max(-facing, 0.0)) * strength;
    float pressed = (0.3 + 0.7 * max(facing, 0.0) + 0.4 * max(-facing, 0.0)) * mix(0.42, 0.75, dark);
    float line = clamp(d + 1.6, 0.0, 1.0) * max(still, pressed * (1.0 - across) * amount);
    float lit = clamp(glow + line * 0.85 + exp(d / 4.0) * 0.035, 0.0, 1.0);
    vec3 rgb = tint.rgb + lit * (1.0 - tint.rgb);
    vec4 c = vec4(rgb, max(tint.a, max(rgb.r, max(rgb.g, rgb.b))));
    float hue = tone.a * amount * (1.0 - across) * (0.1 + 0.34 * exp(-dot(away, away) / (reach * reach)));
    c = c * (1.0 - hue) + vec4(tone.rgb / max(tone.a, 0.001), 1.0) * hue;
    fragColor = c * mask * qt_Opacity;
}
