#version 440
// Pulls a picture of a window through a funnel into its place in the dock. `progress` 0 is the window as it stands, 1 is all of it in the dock.
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 qt_TexCoord0;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float radius;
    vec4 from; // x, y, width, height
    vec4 to;
};
void main() {
    qt_TexCoord0 = qt_MultiTexCoord0;
    vec2 uv = qt_MultiTexCoord0;
    float bend = smoothstep(0.0, 0.45, progress); // First the bottom reaches for the dock
    float slide = smoothstep(0.2, 1.0, progress); // Then the rest follows it
    float bottom = from.y + from.w;
    float y = from.y + uv.y * from.w + bend * uv.y * uv.y * max(0.0, to.y - bottom) + slide * max(0.0, to.y - from.y);
    float k = bend * smoothstep(from.y, max(to.y, from.y + 1.0), y);
    y = mix(y, min(y, to.y + uv.y * to.w), bend);
    float left = mix(from.x, to.x, k);
    float right = mix(from.x + from.z, to.x + to.z, k);
    gl_Position = qt_Matrix * vec4(mix(left, right, uv.x), y, 0.0, 1.0);
}
