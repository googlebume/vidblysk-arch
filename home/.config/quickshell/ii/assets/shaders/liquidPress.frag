#version 440
// Light under the finger and along the edge of a pressed control
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float amount;
    float dark;
    vec2 size;
    vec2 point;
    vec4 corners;
};
void main() {
    vec2 at = qt_TexCoord0 * size;
    vec2 p = at - size * 0.5;
    vec4 four = min(corners, vec4(min(size.x, size.y) * 0.5)); // top left, top right, bottom right, bottom left
    float r = p.x < 0.0 ? (p.y < 0.0 ? four.x : four.w) : (p.y < 0.0 ? four.y : four.z);
    vec2 q = abs(p) - size * 0.5 + r;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    vec2 n = q.x > 0.0 && q.y > 0.0 ? normalize(q) * sign(p) : (q.x > q.y ? vec2(sign(p.x), 0.0) : vec2(0.0, sign(p.y)));
    float inside = smoothstep(0.1, -0.5, d);
    float reach = max(min(size.x, size.y) * 1.1, 26.0);
    float near = exp(-dot(at - point, at - point) / (reach * reach));
    float facing = dot(n, normalize(vec2(-0.45, -1.0)));
    float line = inside * clamp(d + 1.8, 0.0, 1.0);
    float white = near * mix(0.42 * smoothstep(0.0, 7.0, -d), 0.26, dark) + exp(d / 4.0) * 0.22 * near * dark
        + line * (0.3 + 0.7 * max(facing, 0.0) + 0.4 * max(-facing, 0.0)) * (0.45 + 0.55 * near) * mix(0.55, 1.0, dark);
    float shade = line * (1.0 - dark) * (0.14 + 0.1 * max(-facing, 0.0)); // Keeps the edge visible on white
    white = clamp(white, 0.0, 1.0) * inside * amount;
    fragColor = vec4(vec3(white), white + shade * amount * (1.0 - white)) * qt_Opacity;
}
