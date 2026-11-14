#version 440
#extension GL_GOOGLE_include_directive : require
// hull.glsl as a plain fill with a border and an edge light
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    float pad;
    float edge;     // Width of the border
    float light;    // Strength of the edge light
    vec2 size;
    vec4 fill;      // Premultiplied
    vec4 border;
    vec4 bulgeA;    // Center, half size, from the corner of the item
    vec4 bulgeB;
    vec4 bulgeInfo;
};
#include "hull.glsl"
float at(vec2 p) { vec2 h = size * 0.5 - pad; return hullAt(p, vec4(h, h), radius, bulgeA, bulgeB, bulgeInfo); }
void main() {
    vec2 p = qt_TexCoord0 * size - pad;
    float d = at(p), inside = clamp(0.5 - d, 0.0, 1.0);
    vec4 c = fill;
    float line = clamp(d + edge + 0.5, 0.0, 1.0) * step(0.01, edge);
    c = c * (1.0 - border.a * line) + border * line;
    if (light > 0.0) {
        vec2 n = normalize(vec2(at(p + vec2(0.7, 0.0)) - at(p - vec2(0.7, 0.0)), at(p + vec2(0.0, 0.7)) - at(p - vec2(0.0, 0.7))) + 1e-5);
        float facing = dot(n, normalize(vec2(-0.45, -1.0)));
        float w = (0.28 + 0.72 * max(facing, 0.0) + 0.34 * max(-facing, 0.0)) * (clamp(d + 1.6, 0.0, 1.0) + exp(d / 5.0) * 0.16) * light;
        c += clamp(w, 0.0, 1.0) * (1.0 - c);
    }
    fragColor = c * inside * qt_Opacity;
}
