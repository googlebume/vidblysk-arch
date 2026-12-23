#version 440
// The labels over the selected segment, bent by its edge while it moves: a layer effect, on only during the movement.
// See LiquidSelection.qml.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float power; // 0: the labels as they are
    float speed; // Of the segment, -1 to 1
    vec2 size;
    vec4 box;    // The segment: center, half size
};
layout(binding = 1) uniform sampler2D source;
float capsule(vec2 p, vec2 h) {
    float r = min(h.x, h.y);
    vec2 q = abs(p) - h + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
void main() {
    vec2 at = qt_TexCoord0 * size, p = at - box.xy, h = box.zw;
    float r = max(min(h.x, h.y), 1.0), d = capsule(p, h);
    vec2 n = normalize(vec2(capsule(p + vec2(0.5, 0.0), h) - capsule(p - vec2(0.5, 0.0), h),
                            capsule(p + vec2(0.0, 0.5), h) - capsule(p - vec2(0.0, 0.5), h)) + 1e-5);
    float edge = clamp(1.0 + d / r, 0.0, 1.0); // 0 in the middle, 1 at the rim
    // As in liquidLensFlow.frag: the liquid falls behind, so the end that the segment leaves bends the most
    float ahead = clamp(p.x / max(h.x, 1.0) * 1.3, -1.0, 1.0) * clamp(speed, -1.2, 1.2);
    vec2 bent = p * (1.0 - 0.07 * power * (1.0 - edge * edge)) - n * vec2(1.0, 0.3) * edge * edge * r * power * max(0.34 - 0.34 * ahead, 0.0);
    fragColor = mix(texture(source, qt_TexCoord0), texture(source, (box.xy + bent) / size), clamp(0.5 - d, 0.0, 1.0)) * qt_Opacity;
}
