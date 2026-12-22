#version 440
// Light along the edge of a glass surface. No textures, drawn only when the window repaints.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float strength;
    vec2 size;
    vec4 corners;
    float glow; // Of the pointer, 0: the still light
    vec2 point;
    float joints; // How many neighbours it flows into, see LiquidBridge.qml
    mat4 boxesA;
    mat4 boxesB;
    mat4 boxesC;
    mat4 infosA;
    mat4 infosB;
    mat4 infosC;
};
// The same neck as in liquidBridge.frag: how deep this point lies under the common outline
float capsuleBox(vec2 p, vec4 b, float r) {
    r = min(r, min(b.z, b.w));
    vec2 q = abs(p - b.xy) - b.zw + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float joined(vec2 at, float own, vec4 b, vec4 j) { // j: focus, thickness, radius of the other
    if (b.z <= 0.0) return 0.0;
    float m = min(size.y * 0.5, b.w), reach = clamp(m * 1.7, 16.0, 44.0);
    vec2 to = at - j.xy;
    float k = j.z * exp(-dot(to, to) / (reach * reach));
    float h = max(k - abs(own - capsuleBox(at, b, j.w)), 0.0) / max(k, 0.001);
    return smoothstep(0.0, 1.4, h * h * k * 0.25);
}
vec4 pick(int i, mat4 a, mat4 b, mat4 c) { return i < 4 ? a[i] : i < 8 ? b[i - 4] : c[i - 8]; }
float opening(vec2 at, float own) { // 0 inside the common outline with any of the neighbours
    float open = 1.0;
    for (int i = 0; i < 12; i++) {
        if (float(i) >= joints) break;
        open *= 1.0 - joined(at, own, pick(i, boxesA, boxesB, boxesC), pick(i, infosA, infosB, infosC));
    }
    return open;
}
void main() {
    vec2 p = qt_TexCoord0 * size - size * 0.5;
    vec4 four = min(corners, vec4(min(size.x, size.y) * 0.5)); // top left, top right, bottom right, bottom left
    float r = p.x < 0.0 ? (p.y < 0.0 ? four.x : four.w) : (p.y < 0.0 ? four.y : four.z);
    vec2 q = abs(p) - size * 0.5 + r;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; // < 0 inside
    vec2 n = q.x > 0.0 && q.y > 0.0 ? normalize(q) * sign(p) : (q.x > q.y ? vec2(sign(p.x), 0.0) : vec2(0.0, sign(p.y)));
    // Lit from the top left, with a weaker reflection on the opposite edge
    float facing = dot(n, normalize(vec2(-0.45, -1.0)));
    float light = 0.28 + 0.72 * max(facing, 0.0) + 0.34 * max(-facing, 0.0);
    float inside = smoothstep(0.1, -0.5, d);
    // Two edge lines do not fit into a thin bar: it gets a soft highlight along the top instead
    float thin = 1.0 - smoothstep(7.0, 14.0, min(size.x, size.y));
    float line = inside * clamp(d + 1.6, 0.0, 1.0) * (1.0 - thin);
    float shine = inside * (exp(d / 5.0) * 0.16 * (1.0 - thin) + thin * 0.75 * smoothstep(0.35, -0.8, p.y / (size.y * 0.5)));
    float open = opening(qt_TexCoord0 * size, d);
    line *= open; // No edge inside the common outline
    shine *= open;
    vec4 color = vec4((line + shine) * light * strength); // premultiplied white
    if (glow > 0.0) {
        vec2 to = point - qt_TexCoord0 * size;
        float reach = clamp(min(size.x, size.y) * 0.55, 60.0, 170.0);
        float far = dot(to, to) / (reach * reach);
        float near = exp(-far), wide = exp(-far * 0.3);
        // The edge lights up next to the pointer, and its colors slide as the pointer moves
        vec3 rainbow = 0.5 + 0.5 * cos((point.x - point.y + p.x * 1.6 - p.y * 1.6) * 0.022 + d * 0.22 + vec3(0.0, 2.1, 4.2));
        float rim = line * 0.95 + open * inside * (exp(d / 4.0) * 0.30 + exp(-pow((d + 9.0) / 4.5, 2.0)) * 0.10) * (1.0 - thin);
        vec3 lit = mix(vec3(1.0), rainbow, 0.55) * rim * (0.25 * wide + 0.75 * near) + vec3(0.035 * near * inside * (1.0 - thin));
        lit *= glow * min(strength * 1.7, 1.0);
        color.rgb = color.rgb + lit * (1.0 - color.rgb);
        color.a = max(color.a, max(color.r, max(color.g, color.b)));
    }
    fragColor = color * qt_Opacity;
}
