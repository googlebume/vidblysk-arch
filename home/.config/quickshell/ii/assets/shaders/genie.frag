#version 440
// The picture itself, with the round corners of the window
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float radius;
    vec4 from;
    vec4 to;
};
layout(binding = 1) uniform sampler2D source;
void main() {
    vec2 half_size = from.zw * 0.5;
    vec2 q = abs(qt_TexCoord0 * from.zw - half_size) - half_size + radius;
    float edge = length(max(q, 0.0)) - radius;
    fragColor = texture(source, qt_TexCoord0) * clamp(0.5 - edge, 0.0, 1.0) * qt_Opacity;
}
