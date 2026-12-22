#version 440
// Knob of a slider or a switch. glass = 0: a white capsule, 1: a lens over the track.
// The track is computed, not captured, so there is no offscreen texture.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float pad;       // Room for the shadow around the capsule
    float glass;
    float dark;
    float trackHeight;
    float fillX;     // Where the filled part of the track ends, from the center of the knob
    vec2 size;
    vec4 fillColor;
    vec4 trackColor;
    vec4 baseColor;  // What is behind the track
};
float capsule(vec2 p, vec2 h) {
    float r = min(h.x, h.y);
    vec2 q = abs(p) - h + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
vec3 behind(vec2 s) {
    vec4 c = mix(fillColor, trackColor, smoothstep(-2.5, 2.5, s.x - fillX));
    float inTrack = smoothstep(-0.9, 0.9, trackHeight * 0.5 - abs(s.y));
    return mix(baseColor.rgb, c.rgb, c.a * inTrack);
}
void main() {
    vec2 p = qt_TexCoord0 * size - size * 0.5;
    vec2 h = size * 0.5 - pad;
    float r = min(h.x, h.y);
    float d = capsule(p, h);
    vec2 n = normalize(vec2(capsule(p + vec2(0.5, 0.0), h) - capsule(p - vec2(0.5, 0.0), h),
                            capsule(p + vec2(0.0, 0.5), h) - capsule(p - vec2(0.0, 0.5), h)) + 1e-5);
    float inside = clamp(0.5 - d, 0.0, 1.0);
    float edge = clamp(1.0 + d / (r * 0.75), 0.0, 1.0); // 0 in the middle, 1 at the rim
    // A thin track is magnified; a tall one is drawn smaller, so that its edge shows through the lens
    float tall = smoothstep(0.5, 0.9, trackHeight * 0.5 / h.y);
    float zoom = mix(0.62, 1.22, tall);
    float bend = edge * edge * edge * r * mix(0.32, -0.25, tall);
    // Slightly different bending per channel gives the colored fringe of thick glass
    vec3 lens = vec3(behind(p * zoom - n * bend * 0.7).r, behind(p * zoom - n * bend).g, behind(p * zoom - n * bend * 1.3).b);
    float up = clamp(0.5 - p.y / h.y * 0.5, 0.0, 1.0); // 1 at the top
    lens = mix(lens, vec3(1.0), 0.08 + 0.10 * (1.0 - dark) + 0.30 * tall * up * up + 0.10 * tall);

    float facing = dot(n, normalize(vec2(-0.45, -1.0)));
    float line = smoothstep(-2.4, -0.6, d);
    float light = line * (0.25 + 0.75 * max(facing, 0.0) + 0.5 * max(-facing, 0.0)) + 0.35 * edge * edge * max(facing, 0.0);
    lens = mix(lens, vec3(1.0), clamp(light, 0.0, 1.0));
    lens *= 1.0 - 0.16 * smoothstep(0.55, 1.0, edge) * (1.0 - line) * (1.0 - max(facing, 0.0));

    vec3 solid = vec3(1.0) - 0.05 * smoothstep(0.2, 1.0, p.y / r);
    vec3 body = mix(solid, lens, glass);

    float drop = capsule(p - vec2(0.0, 1.0 + glass * 1.5), h);
    float t = clamp(1.0 - drop / (pad - 2.5), 0.0, 1.0);
    float shadow = t * t * mix(0.2, 0.3, glass);
    float outline = 0.12 * clamp(1.0 - abs(d), 0.0, 1.0) * (1.0 - glass * 0.5);
    fragColor = vec4(body * inside * (1.0 - outline), inside + shadow * (1.0 - inside)) * qt_Opacity;
}
