#version 440
// backgroundExtensionEffect: mirrored copies of the picture around it.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 inner; // Place of the picture in this item, 0…1
};
layout(binding = 1) uniform sampler2D picture;
void main() {
    vec2 at = (qt_TexCoord0 - inner.xy) / inner.zw;
    at = abs(at);
    at = 1.0 - abs(1.0 - mod(at, 2.0));
    fragColor = texture(picture, at) * qt_Opacity;
}
