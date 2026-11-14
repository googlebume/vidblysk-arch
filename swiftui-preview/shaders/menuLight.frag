#version 440
// Light under the pointer inside a rounded shape: the highlighted row of a menu, a tile, a round action.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    float amount;
    float reach;
    vec2 size;
    vec2 at;
};
void main() {
    vec2 p = qt_TexCoord0 * size, h = size * 0.5, q = abs(p - h) - h + min(radius, min(h.x, h.y));
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - min(radius, min(h.x, h.y));
    vec2 to = p - at;
    float glow = exp(-dot(to, to) / (reach * reach));
    float edge = clamp(1.0 + d / 2.0, 0.0, 1.0);
    fragColor = vec4(clamp(amount * glow * (0.3 + 0.55 * edge), 0.0, 1.0) * clamp(0.5 - d, 0.0, 1.0)) * qt_Opacity;
}
