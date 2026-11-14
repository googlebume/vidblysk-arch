#version 440
#extension GL_GOOGLE_include_directive : require
// The shadow of a translucent surface: only around it, nothing below it, or the fill would get dark
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    float pad;
    float blur;
    float drop;     // How far it lies lower
    vec2 size;
    vec4 shade;     // Premultiplied
    vec4 bulgeA;
    vec4 bulgeB;
    vec4 bulgeInfo;
};
#include "hull.glsl"
float at(vec2 p) { vec2 h = size * 0.5 - pad; return hullAt(p, vec4(h, h), radius, bulgeA, bulgeB, bulgeInfo); }
void main() {
    vec2 p = qt_TexCoord0 * size - pad;
    float outside = clamp(0.5 + at(p), 0.0, 1.0);
    fragColor = shade * (1.0 - smoothstep(-blur, blur, at(p - vec2(0.0, drop)))) * outside * qt_Opacity;
}
