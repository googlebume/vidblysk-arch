#version 440
layout(location = 0) in vec2 uv;
layout(location = 1) in float shade;
layout(location = 0) out vec4 color;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float reach;
    vec2 size;
    vec2 grip;
    vec2 near;
    vec2 far;
};
layout(binding = 1) uniform sampler2D source;
void main() {
    vec4 c = texture(source, uv);
    color = vec4(c.rgb + c.a * shade * (shade > 0.0 ? 1.0 - c.rgb / max(c.a, 0.001) : c.rgb / max(c.a, 0.001)), c.a) * qt_Opacity;
}
