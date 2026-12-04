#version 440
// Icons without a panel: a thin light line right at the shape and a soft shadow around it, so they are seen on any background
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size; // px
};
layout(binding = 1) uniform sampler2D ink;
void main() {
    vec4 c = texture(ink, qt_TexCoord0);
    float line = 0.0, near = 0.0;
    for (int i = 0; i < 16; i++) {
        float turn = float(i) * 0.3926991, far = 2.0 + 1.5 * mod(float(i), 4.0);
        vec2 way = vec2(cos(turn), sin(turn)) / size;
        line = max(line, texture(ink, qt_TexCoord0 + way).a);
        near += texture(ink, qt_TexCoord0 + way * far - vec2(0.0, 1.0) / size).a;
    }
    // Stays under 0.35: from there on Hyprland blurs what is behind
    float shadow = min(1.0, near / 16.0 * 1.5) * 0.3;
    vec4 edge = vec4(0.0, 0.0, 0.0, shadow);
    float light = line * 0.3;
    edge = vec4(light) + edge * (1.0 - light);
    fragColor = (c + edge * (1.0 - c.a)) * qt_Opacity;
}
