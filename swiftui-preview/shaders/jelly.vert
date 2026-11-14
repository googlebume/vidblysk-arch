#version 440
// A sheet held at one point: the farther a corner is from the hand, the more it stays behind
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 uv;
layout(location = 1) out float shade;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float reach;
    vec2 size;
    vec2 grip;
    vec2 near;
    vec2 far;
};
void main() {
    uv = qt_MultiTexCoord0;
    vec2 p = uv * size, d = p - grip;
    float w = smoothstep(0.0, 1.0, length(d) / reach);
    vec2 lag = mix(near, far, w) * w;
    // What stays behind is pulled thin across, what is pushed together swells: the area is kept
    float len = length(lag);
    vec2 along = len > 0.001 ? lag / len : vec2(1.0, 0.0), across = vec2(-along.y, along.x);
    float tension = clamp(dot(d, along) * len / (reach * reach), -0.35, 0.45);
    p += lag - across * dot(d, across) * tension * 0.55;
    shade = -tension * 0.35;
    gl_Position = qt_Matrix * vec4(p, 0.0, 1.0);
}
