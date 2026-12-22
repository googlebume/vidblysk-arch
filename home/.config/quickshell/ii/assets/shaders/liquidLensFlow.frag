#version 440
// Knob of a slider or a switch. glass = 0: a white capsule, 1: a lens over the track.
// Used while the knob is held with the full liquid glass, see LiquidKnob.qml. Everything around the track is the real
// picture under the lens: text, lines, neighbours. The track itself is computed, because its fill flows.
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
    float speed;     // Of the knob, -1 to 1
    float slosh;     // How far the fill has run ahead of the knob, px
    float time;
    float life;      // 0: at rest, 1: everything plays
    float place;     // Center of the knob, from the start of the track
    float trackLength;
    vec2 seen;       // Size of the picture under the lens
};
layout(binding = 1) uniform sampler2D under;
float capsule(vec2 p, vec2 h) {
    float r = min(h.x, h.y);
    vec2 q = abs(p) - h + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
// The fill is a liquid: its end lags, leans and ripples, and the ends of the track show through
vec3 behind(vec2 s, vec2 g) { // g: the place outside that the rim shows
    float rush = abs(speed);
    float y = s.y / max(trackHeight * 0.5, 1.0);
    float end = fillX + slosh * (1.0 - 0.45 * y * y) + sin(y * 2.2 + time * 9.0) * (0.5 * life + 2.0 * rush);
    float soft = 1.6 + 5.0 * rush;
    // The empty part of the track is taken from the picture, from the side where it is empty
    vec4 bare = texture(under, vec2(fillX + abs(s.x - fillX) + 1.5, s.y * 0.8) / seen + 0.5);
    float empty = smoothstep(-soft, soft, s.x - end);
    vec3 paint = mix(baseColor.rgb, fillColor.rgb, fillColor.a);
    if (fillX < 1e3) paint = mix(paint, bare.rgb + baseColor.rgb * (1.0 - bare.a), empty);
    float swell = sin(s.x * 0.28 - time * 7.0 + place * 0.12) * (0.25 * life + 1.1 * rush);
    float d = capsule(s - vec2(trackLength * 0.5 - place, 0.0), vec2(trackLength, trackHeight + swell) * 0.5);
    // Light gathered by the waves, it runs through the fill
    float wave = sin(s.x * 0.21 + s.y * 0.16 - time * 3.1 + place * 0.07) + sin(s.x * 0.13 - s.y * 0.23 + time * 2.3 - place * 0.11);
    vec3 lit = paint + (0.07 * life + 0.13 * rush) * smoothstep(0.5, 1.9, wave) - 0.05 * life * smoothstep(0.4, 1.9, -wave);
    vec4 real = texture(under, g / seen + 0.5);
    vec3 ground = real.rgb + baseColor.rgb * (1.0 - real.a);
    return mix(ground, lit, smoothstep(0.9, -0.9, d));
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
    float zoom = mix(mix(0.72, 1.0, edge * edge), 1.22, tall); // Larger in the middle, squeezed towards the rim
    float bend = edge * edge * edge * r * mix(-0.30, -0.25, tall); // Outwards: what the rim covers stays in sight, bent
    float spread = 0.3;
    // Bends more, and splits the colors more, the faster it goes
    bend *= 1.0 + 0.7 * abs(speed);
    spread += 0.45 * abs(speed);
    // Slightly different bending per channel gives the colored fringe of thick glass
    // The lens gathers a wider strip than it covers, so what is next to it shows inside, as tall as it is and bent into an arc
    float side = p.x / h.x, bow = p.y / h.y;
    vec2 out1 = vec2(side * (19.0 + 6.0 * abs(speed)) - side * abs(side) * bow * bow * 11.0, -p.y * 0.14) + n * edge * edge * edge * 5.0;
    float split = 0.045 + 0.07 * abs(speed);
    vec3 lens = vec3(behind(p * zoom - n * bend * (1.0 - spread), p + out1 * (1.0 - split)).r,
                     behind(p * zoom - n * bend, p + out1).g,
                     behind(p * zoom - n * bend * (1.0 + spread), p + out1 * (1.0 + split)).b);
    float up = clamp(0.5 - p.y / h.y * 0.5, 0.0, 1.0); // 1 at the top
    lens = mix(lens, vec3(1.0), 0.08 + 0.10 * (1.0 - dark) + 0.30 * tall * up * up + 0.10 * tall);

    // The light slides along the rim as the knob moves
    float turn = 0.9 * speed + 0.35 * life * sin(place * 0.045 + time * 1.3);
    float facing = dot(n, normalize(vec2(-0.45 - turn, -1.0)));
    float line = smoothstep(-2.4, -0.6, d);
    float light = line * (0.25 + 0.75 * max(facing, 0.0) + 0.5 * max(-facing, 0.0)) + 0.35 * edge * edge * max(facing, 0.0);
    lens = mix(lens, vec3(1.0), clamp(light, 0.0, 1.0));
    lens *= 1.0 - 0.16 * smoothstep(0.55, 1.0, edge) * (1.0 - line) * (1.0 - max(facing, 0.0));

    {
        float angle = atan(n.y, n.x);
        vec3 rainbow = 0.5 + 0.5 * cos(angle * 2.0 + place * 0.06 + time * 1.7 + d * 0.35 + vec3(0.0, 2.1, 4.2));
        lens += (rainbow - 0.35) * edge * edge * (1.0 - 0.6 * line) * (0.10 + 0.14 * life + 0.25 * abs(speed)) * mix(0.6, 1.0, dark);
        // A glint that crosses the lens
        float glint = (p.x + p.y * 0.6) / h.x - 1.7 * sin(place * 0.035 + time * 1.1);
        lens += exp(-glint * glint * 14.0) * (0.11 * life + 0.12 * abs(speed)) * (1.0 - edge * 0.5);
        lens = clamp(lens, 0.0, 1.0);
    }

    vec3 solid = vec3(1.0) - 0.05 * smoothstep(0.2, 1.0, p.y / r);
    vec3 body = mix(solid, lens, glass);

    float drop = capsule(p - vec2(0.0, 1.0 + glass * 1.5), h);
    float t = clamp(1.0 - drop / (pad - 2.5), 0.0, 1.0);
    float shadow = t * t * mix(0.2, 0.3, glass);
    float outline = 0.12 * clamp(1.0 - abs(d), 0.0, 1.0) * (1.0 - glass * 0.5);
    fragColor = vec4(body * inside * (1.0 - outline), inside + shadow * (1.0 - inside)) * qt_Opacity;
}
