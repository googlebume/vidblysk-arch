#version 440
// The light on a tilted card: a soft spot under the pointer and a bright edge on that side
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 color;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    vec2 size;
    vec2 point;
    float amount;
};
void main() {
    vec2 p = qt_TexCoord0 * size, half_ = size * 0.5, q = abs(p - half_) - half_ + radius;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    float far = length(p - point) / max(size.x, size.y);
    float spot = 0.30 * exp(-far * far * 7.0);
    float edge = smoothstep(-2.2, -0.6, d) * exp(-far * far * 3.0) * 0.75;
    float a = (spot + edge) * amount * clamp(0.5 - d, 0.0, 1.0) * qt_Opacity;
    color = vec4(a);
}
