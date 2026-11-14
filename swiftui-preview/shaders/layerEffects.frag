#version 440
// Samples of .colorEffect, .distortionEffect and .layerEffect. An own shader for SLayerEffect takes the same block.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float kind;
    float amount;
    float time;
    vec2 size;
    vec2 point;  // px
    vec4 tint;
};
layout(binding = 1) uniform sampler2D source;
vec4 layerAt(vec2 p) { vec2 q = p / size; return q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0 ? vec4(0.0) : texture(source, q); }
void main() {
    vec2 p = qt_TexCoord0 * size;
    vec4 c = layerAt(p);
    int k = int(kind + 0.5);
    if (k == 0) { // color: stripes in the tint
        float on = step(0.5, fract((p.x + p.y) / 22.0 - time * 0.5));
        c.rgb = mix(c.rgb, tint.rgb * c.a, on * amount * 0.7);
    } else if (k == 1) { // distortion: a wave
        c = layerAt(p + vec2(0.0, sin(p.x / 26.0 + time * 4.0) * amount * 10.0));
    } else if (k == 2) { // layer: circles from the point
        vec2 d = p - point; float r = length(d), w = sin(r / 9.0 - time * 7.0) * exp(-r / 90.0) * amount;
        c = layerAt(p + (r > 0.0 ? d / r : vec2(0.0)) * w * 11.0);
        c.rgb += w * 0.16 * c.a;
    } else if (k == 3) { // layer: big pixels
        float s = 1.0 + floor(amount * 15.0);
        c = layerAt((floor(p / s) + 0.5) * s);
    } else if (k == 4) { // layer: color channels apart
        vec2 o = vec2(amount * 7.0, 0.0);
        vec4 a = layerAt(p - o), b = layerAt(p + o);
        c = vec4(a.r, c.g, b.b, max(c.a, max(a.a, b.a)));
    } else if (k == 5) { // distortion: a loupe under the point
        vec2 d = p - point; float r = length(d) / 60.0;
        if (r < 1.0) c = layerAt(point + d * (1.0 - amount * 0.55 * (1.0 - r * r)));
    }
    fragColor = c * qt_Opacity;
}
