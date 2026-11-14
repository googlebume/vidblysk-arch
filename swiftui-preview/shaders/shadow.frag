#version 440
// A soft shadow of a rounded rectangle, the same curve as RectangularShadow of Qt
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    float blur;
    vec2 size; // With the margin
    vec4 color;
};
void main() {
    float inset = 0.805 * blur + 0.85, reach = 2.112 * blur + 0.65;
    vec2 half_ = size * 0.5 - blur - inset;
    float r = max(min(0.0, min(half_.x, half_.y) * 0.75), radius - 0.78 * blur + 0.6); // A small thing with a wide shadow: rounder
    vec2 q = max(abs((qt_TexCoord0 - 0.5) * size) - half_ + r, 0.0);
    float a = 1.0 - smoothstep(0.0, reach, length(q) - r);
    fragColor = color * (a * a * qt_Opacity);
}
