#version 440
layout(location = 0) in vec4 tone;
layout(location = 1) in vec2 at;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float columns;
    float rows;
    float smoothColors;
    float radius;
    vec2 size;
    mat4 px;
    mat4 py;
    mat4 red;
    mat4 green;
    mat4 blue;
};
void main() {
    vec2 q = abs(at - size * 0.5) - size * 0.5 + radius;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    float grain = fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5; // Against banding
    fragColor = vec4(tone.rgb + grain / 255.0, 1.0) * clamp(0.5 - d, 0.0, 1.0) * qt_Opacity;
}
