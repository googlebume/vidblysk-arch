#version 440
// What is inside of a widget without a background: light and dark change places where the wallpaper needs it, and a soft edge keeps it apart
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float flip;      // 0…1
    float edge;      // Strength of the soft edge
    float dark;      // 1: the ink is dark, so its edge is light
    vec2 size;       // px
    vec4 keep;       // A picture that stays as it is: left, top, right, bottom in px
    float some;      // 1: there are places in `same`
};
layout(binding = 1) uniform sampler2D ink;
layout(binding = 2) uniform sampler2D same; // Where the colors stay, too
void main() {
    vec2 p = qt_TexCoord0 * size;
    vec4 c = texture(ink, qt_TexCoord0);
    if (p.x >= keep.x && p.y >= keep.y && p.x < keep.z && p.y < keep.w) { fragColor = c * qt_Opacity; return; }
    vec4 plain = c;
    float stay = some > 0.5 ? texture(same, qt_TexCoord0).a : 0.0;
    if (stay > 0.996) { fragColor = c * qt_Opacity; return; }
    if (c.a > 0.003) {
        vec3 rgb = c.rgb / c.a;
        float sum = max(rgb.r, max(rgb.g, rgb.b)) + min(rgb.r, min(rgb.g, rgb.b));
        rgb = clamp(rgb + (1.0 - sum) * flip, 0.0, 1.0); // The other lightness of the same hue
        float a = pow(c.a, 0.75); // Tracks and fills are too pale without a plate
        c = vec4(rgb * a, a);
    }
    float near = 0.0;
    for (int i = 0; i < 12; i++) {
        float turn = float(i) * 0.5236, far = mod(float(i), 2.0) < 0.5 ? 2.0 : 4.5;
        near += texture(ink, qt_TexCoord0 + vec2(cos(turn), sin(turn)) * far / size).a;
    }
    float glow = min(1.0, near / 12.0 * 1.7) * edge * (1.0 - c.a);
    fragColor = mix(vec4(c.rgb + vec3(dark) * glow, c.a + glow), plain, stay) * qt_Opacity;
}
