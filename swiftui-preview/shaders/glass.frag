#version 440
// Simple frosted plate, for SMaterial, SPanel and the segmented picker. The full glass is glassPlate.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    float bend;      // px, how far the edge reaches into the picture
    float rim;       // Strength of the edge light
    vec2 size;
    vec4 tint;       // Premultiplied
};
layout(binding = 1) uniform sampler2D under;
float box(vec2 p, vec2 h, float r) {
    vec2 q = abs(p) - h + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
void main() {
    vec2 p = qt_TexCoord0 * size - size * 0.5, h = size * 0.5;
    float r = min(radius, min(h.x, h.y));
    float d = box(p, h, r);
    vec2 n = normalize(vec2(box(p + vec2(0.5, 0.0), h, r) - box(p - vec2(0.5, 0.0), h, r),
                            box(p + vec2(0.0, 0.5), h, r) - box(p - vec2(0.0, 0.5), h, r)) + 1e-5);
    float reach = clamp(min(h.x, h.y) * 0.7, 6.0, 22.0);
    float edge = clamp(1.0 + d / reach, 0.0, 1.0);
    vec2 at = clamp((p - n * edge * edge * edge * bend) / size + 0.5, 0.0, 1.0);
    vec4 back = texture(under, at);
    vec3 c = back.rgb * (1.0 - tint.a) + tint.rgb;
    float facing = dot(n, normalize(vec2(-0.45, -1.0)));
    float light = 0.28 + 0.72 * max(facing, 0.0) + 0.34 * max(-facing, 0.0);
    float line = clamp(d + 1.6, 0.0, 1.0) + exp(d / 5.0) * 0.16;
    c = mix(c, vec3(1.0), clamp(line * light * rim, 0.0, 1.0));
    float inside = clamp(0.5 - d, 0.0, 1.0);
    fragColor = vec4(c, 1.0) * inside * qt_Opacity;
}
