#version 440
// A label on a material: the color behind it, pushed towards the ink. Weak levels keep more of the background.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float real;      // 0: no material below, a plain translucent ink
    float amount;
    float thickness;
    vec4 ink;
    vec4 base;
    vec4 place;
};
layout(binding = 1) uniform sampler2D shape;
layout(binding = 2) uniform sampler2D under;
void main() {
    float a = texture(shape, qt_TexCoord0).a;
    if (real < 0.5) { fragColor = vec4(ink.rgb, 1.0) * a * amount * qt_Opacity; return; }
    vec3 back = texture(under, clamp(place.xy + qt_TexCoord0 * place.zw, 0.0, 1.0)).rgb;
    float grey = dot(back, vec3(0.2126, 0.7152, 0.0722));
    vec3 rich = clamp(mix(vec3(grey), back, 1.6), 0.0, 1.0);
    vec3 surface = mix(back, base.rgb, thickness);
    // Between the surface and the ink, colored by the light that comes through
    vec3 lit = mix(surface, ink.rgb, amount);
    vec3 c = mix(lit, ink.r > 0.5 ? max(lit, rich) : min(lit, rich), 0.35 * (1.0 - amount));
    fragColor = vec4(c, 1.0) * a * qt_Opacity;
}
