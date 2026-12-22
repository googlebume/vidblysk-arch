#version 440
// Light under the finger and along the edge of a pressed control
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float amount;
    float dark;
    vec2 size;
    vec2 point;
    vec4 corners;
    float flow; // 1: the full liquid glass
    float wave; // How far the ring has run from the pointer, px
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
    vec2 at = qt_TexCoord0 * size;
    vec2 p = at - size * 0.5;
    vec4 four = min(corners, vec4(min(size.x, size.y) * 0.5)); // top left, top right, bottom right, bottom left
    float r = p.x < 0.0 ? (p.y < 0.0 ? four.x : four.w) : (p.y < 0.0 ? four.y : four.z);
    vec2 q = abs(p) - size * 0.5 + r;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    vec2 n = q.x > 0.0 && q.y > 0.0 ? normalize(q) * sign(p) : (q.x > q.y ? vec2(sign(p.x), 0.0) : vec2(0.0, sign(p.y)));
    float inside = smoothstep(0.1, -0.5, d);
    float reach = max(min(size.x, size.y) * 1.1, 26.0);
    float near = exp(-dot(at - point, at - point) / (reach * reach));
    float facing = dot(n, normalize(vec2(-0.45, -1.0)));
    float open = opening(at, d);
    float line = inside * clamp(d + 1.8, 0.0, 1.0) * open;
    float white = near * mix(0.42 * smoothstep(0.0, 7.0, -d), 0.26, dark) + exp(d / 4.0) * 0.22 * near * dark * open
        + line * (0.3 + 0.7 * max(facing, 0.0) + 0.4 * max(-facing, 0.0)) * (0.45 + 0.55 * near) * mix(0.55, 1.0, dark);
    float shade = line * (1.0 - dark) * (0.14 + 0.1 * max(-facing, 0.0)); // Keeps the edge visible on white
    white = clamp(white, 0.0, 1.0) * inside * amount;
    vec3 lit = vec3(white);
    if (flow > 0.5) {
        float away = length(at - point);
        float ring = exp(-pow((away - wave) / 7.0, 2.0)) * exp(-wave / 90.0);
        vec3 rainbow = 0.5 + 0.5 * cos(away * 0.11 - wave * 0.05 + (point.x - point.y) * 0.03 + vec3(0.0, 2.1, 4.2));
        lit += (rainbow * (line * 0.5 * (0.3 + near) + ring * 0.34) + ring * 0.08) * inside * amount * (1.0 - lit);
        white = max(white, max(lit.r, max(lit.g, lit.b)));
    }
    fragColor = vec4(lit, white + shade * amount * (1.0 - white)) * qt_Opacity;
}
