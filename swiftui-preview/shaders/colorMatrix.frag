#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float toAlpha; // luminanceToAlpha
    mat4 matrix;
    vec4 offset;
};
layout(binding = 1) uniform sampler2D source;
void main() {
    vec4 c = texture(source, qt_TexCoord0);
    if (c.a > 0.0) c.rgb /= c.a;
    c = clamp(matrix * c + offset * vec4(1.0, 1.0, 1.0, 1.0), 0.0, 1.0);
    c.a *= mix(1.0, step(0.0001, texture(source, qt_TexCoord0).a), step(0.0001, offset.a)); // An offset of alpha must not paint the empty area
    if (toAlpha > 0.5) c = vec4(0.0, 0.0, 0.0, c.a * dot(c.rgb, vec3(0.2126, 0.7152, 0.0722)));
    fragColor = vec4(c.rgb * c.a, c.a) * qt_Opacity;
}
