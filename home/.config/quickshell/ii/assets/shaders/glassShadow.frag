#version 440
// Shadow of a rounded rectangle, cut out under the shape so it does not darken translucent glass.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    float spread;
    vec2 size;
    vec4 color;
};
float box(vec2 p, vec2 halfSize, float r) {
    vec2 q = abs(p) - halfSize + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
void main() {
    vec2 halfSize = size * 0.5 - spread;
    float r = min(radius, min(halfSize.x, halfSize.y));
    vec2 p = qt_TexCoord0 * size - size * 0.5;
    float hole = clamp(box(p, halfSize, r) + 0.5, 0.0, 1.0);
    float t = clamp(1.0 - box(p - vec2(0.0, 1.5), halfSize, r) / (spread - 1.5), 0.0, 1.0);
    fragColor = color * t * t * hole * qt_Opacity;
}
