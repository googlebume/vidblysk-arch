#version 440
// The modes of CoreGraphics. Formulas: W3C Compositing and Blending.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float mode;
};
layout(binding = 1) uniform sampler2D below;
layout(binding = 2) uniform sampler2D above;
float lum(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }
float sat(vec3 c) { return max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)); }
vec3 setLum(vec3 c, float l) {
    c += l - lum(c);
    float n = min(c.r, min(c.g, c.b)), x = max(c.r, max(c.g, c.b));
    if (n < 0.0) c = l + (c - l) * l / (l - n);
    if (x > 1.0) c = l + (c - l) * (1.0 - l) / (x - l);
    return c;
}
vec3 setSat(vec3 c, float s) { float n = min(c.r, min(c.g, c.b)), x = max(c.r, max(c.g, c.b)); return x > n ? (c - n) * s / (x - n) : vec3(0.0); }
vec3 hard(vec3 b, vec3 s) { return mix(2.0 * b * s, 1.0 - 2.0 * (1.0 - b) * (1.0 - s), step(0.5, s)); }
void main() {
    vec4 B = texture(below, qt_TexCoord0), S = texture(above, qt_TexCoord0);
    vec3 b = B.a > 0.0 ? B.rgb / B.a : vec3(0.0), s = S.a > 0.0 ? S.rgb / S.a : vec3(0.0), r = s;
    int m = int(mode + 0.5);
    if (m == 1) r = b * s;
    else if (m == 2) r = b + s - b * s;
    else if (m == 3) r = hard(s, b);
    else if (m == 4) r = min(b, s);
    else if (m == 5) r = max(b, s);
    else if (m == 6) r = mix(min(vec3(1.0), b / max(1.0 - s, 1e-4)), vec3(0.0), step(b, vec3(0.0)));
    else if (m == 7) r = mix(1.0 - min(vec3(1.0), (1.0 - b) / max(s, 1e-4)), vec3(1.0), step(vec3(1.0), b));
    else if (m == 8) {
        vec3 d = mix(((16.0 * b - 12.0) * b + 4.0) * b, sqrt(b), step(0.25, b));
        r = mix(b - (1.0 - 2.0 * s) * b * (1.0 - b), b + (2.0 * s - 1.0) * (d - b), step(0.5, s));
    }
    else if (m == 9) r = hard(b, s);
    else if (m == 10) r = abs(b - s);
    else if (m == 11) r = b + s - 2.0 * b * s;
    else if (m == 12) r = setLum(setSat(s, sat(b)), lum(b));
    else if (m == 13) r = setLum(setSat(b, sat(s)), lum(b));
    else if (m == 14) r = setLum(s, lum(b));
    else if (m == 15) r = setLum(b, lum(s));
    vec4 o = vec4(S.rgb * (1.0 - B.a) + B.rgb * (1.0 - S.a) + S.a * B.a * r, S.a + B.a - S.a * B.a);
    if (m == 16) o = vec4(S.rgb * B.a + B.rgb * (1.0 - S.a), B.a);          // sourceAtop
    else if (m == 17) o = B + S * (1.0 - B.a);                              // destinationOver
    else if (m == 18) o = B * (1.0 - S.a);                                  // destinationOut
    else if (m == 19) { o.a = min(1.0, S.a + B.a); o.rgb = max(vec3(0.0), o.a - (S.a - S.rgb) - (B.a - B.rgb)); } // plusDarker
    else if (m == 20) o = min(vec4(1.0), S + B);                            // plusLighter
    fragColor = o * qt_Opacity;
}
