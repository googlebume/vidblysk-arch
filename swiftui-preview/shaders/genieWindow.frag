#version 440
layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 color;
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
    vec2 half_ = from.zw * 0.5, q = abs(uv * from.zw - half_) - half_ + radius;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    float gone = smoothstep(0.9, 1.0, progress); // Melts into the tile at the very end
    color = texture(source, uv) * clamp(0.5 - d, 0.0, 1.0) * (1.0 - gone) * qt_Opacity;
}
