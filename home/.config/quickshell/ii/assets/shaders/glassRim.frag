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
};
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
    float glow = inside * (exp(d / 5.0) * 0.16 * (1.0 - thin) + thin * 0.75 * smoothstep(0.35, -0.8, p.y / (size.y * 0.5)));
    fragColor = vec4((line + glow) * light * strength * qt_Opacity); // premultiplied white
}
