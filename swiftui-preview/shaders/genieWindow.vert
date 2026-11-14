#version 440
// A window that is poured into a tile below it. After the genie of the shell, with a neck that curves and works in both ways
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 uv;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float radius;
    vec4 from; // x, y, width, height
    vec4 to;
};
void main() {
    uv = qt_MultiTexCoord0;
    float bend = smoothstep(0.0, 0.42, progress); // First the bottom edge reaches for the tile
    float slide = smoothstep(0.16, 1.0, progress); // Then the rest is drawn after it
    float bottom = from.y + from.w, end = to.y + to.w;
    float y = from.y + uv.y * from.w + bend * uv.y * uv.y * max(0.0, to.y - bottom) + slide * max(0.0, end - from.y) * (1.0 - 0.12 * sin(3.1416 * slide) * uv.y);
    y = mix(y, min(y, to.y + uv.y * to.w), bend);
    float way = clamp((y - from.y) / max(1.0, to.y - from.y), 0.0, 1.0);
    float k = bend * way * way * (3.0 - 2.0 * way); // The sides are a curve, vertical at both ends
    float left = mix(from.x, to.x, k), right = mix(from.x + from.z, to.x + to.z, k);
    gl_Position = qt_Matrix * vec4(mix(left, right, uv.x), y, 0.0, 1.0);
}
