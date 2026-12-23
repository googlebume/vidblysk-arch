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
    vec4 fillColor;  // Colors come premultiplied
    vec4 trackColor;
    vec4 baseColor;  // What is behind the track
    float speed;     // Of the knob, -1 to 1, a little more when it springs back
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
vec3 behind(vec2 s, vec2 g, float blur) { // g: the place outside that the rim shows, blur: half of the width of an edge, px
    float rush = min(abs(speed), 1.0);
    float y = s.y / max(trackHeight * 0.5, 1.0);
    float end = fillX + slosh * (1.0 - 0.2 * y * y) + sin(y * 2.2 + time * 9.0) * (0.4 * life + 0.8 * rush);
    float soft = 1.3 + 2.0 * rush;
    float empty = smoothstep(-soft, soft, s.x - end);
    vec3 paint = baseColor.rgb * (1.0 - fillColor.a) + fillColor.rgb;
    float swell = sin(s.x * 0.28 - time * 7.0 + place * 0.12) * (0.25 * life + 1.1 * rush);
    float d = capsule(s - vec2(trackLength * 0.5 - place, 0.0), vec2(trackLength, trackHeight + swell) * 0.5);
    // Light gathered by the waves, it runs through the fill
    float wave = sin(s.x * 0.21 + s.y * 0.16 - time * 3.1 + place * 0.07) + sin(s.x * 0.13 - s.y * 0.23 + time * 2.3 - place * 0.11);
    // The real track would peek out from under the bent one: next to it, what is above or below it is shown
    float own = capsule(g - vec2(trackLength * 0.5 - place, 0.0), vec2(trackLength, trackHeight) * 0.5);
    g.y = mix(g.y, (g.y < 0.0 ? -1.0 : 1.0) * (trackHeight * 0.5 + 1.5), smoothstep(1.5, -0.5, own));
    vec4 real = texture(under, g / seen + 0.5);
    vec3 ground = real.rgb + baseColor.rgb * (1.0 - real.a);
    if (fillX < 1e3) paint = mix(paint, ground * (1.0 - trackColor.a) + trackColor.rgb, empty);
    vec3 lit = paint + (0.07 * life + 0.08 * rush) * smoothstep(0.5, 1.9, wave) - 0.05 * life * smoothstep(0.4, 1.9, -wave);
    return mix(ground, lit, smoothstep(blur, -blur, d));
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
    // Along its way a thin track is magnified; a tall one is drawn smaller, so that its edge shows through the lens
    float tall = smoothstep(0.5, 0.9, trackHeight * 0.5 / h.y);
    float zoom = mix(mix(0.72, 1.0, edge * edge), 1.22, tall); // Larger in the middle, squeezed towards the rim
    float bend = edge * edge * edge * r * mix(-0.30, -0.25, tall); // Outwards: what the rim covers stays in sight, bent
    float side = p.x / h.x, bow = p.y / h.y;
    // The track runs along the flat way of the capsule, so only what the bending does to its outline can be seen. It fans
    // out around the curved ends. In motion the liquid falls behind: the end it leaves fills up, the end in front gets thin
    float rush = min(abs(speed), 1.0), ahead = clamp(side * 1.3, -1.0, 1.0) * clamp(speed, -1.2, 1.2); // > 0 at the end in front
    float fan = clamp(0.60 - 0.60 * ahead, 0.0, 0.97) * smoothstep(0.2, 1.0, abs(side)) * edge * edge * (3.0 - 2.0 * edge);
    float narrow = 1.0 + 0.55 * rush * (1.0 - edge * edge) * (1.0 - 0.6 * tall) + 0.9 * max(ahead, 0.0) * edge;
    // Away from the ends the track is not made taller: only the bent part reaches for the rim
    float level = mix(mix(1.05, 1.5, tall), zoom, smoothstep(0.35, 1.0, abs(side)));
    float across = level * narrow * (1.0 - fan);
    vec2 s = vec2(p.x * zoom - n.x * bend * (1.0 + 1.6 * ahead), (p.y * level - n.y * bend * (1.0 - abs(n.x))) * narrow * (1.0 - fan));
    // The lens gathers a wider strip than it covers, so what is next to it shows inside, as tall as it is and bent into an arc
    vec2 g = p + vec2(side * (19.0 + 9.0 * ahead) - side * abs(side) * bow * bow * 11.0, -p.y * 0.14) + n * edge * edge * edge * 5.0;
    vec3 lens = behind(s, g, max(0.9 * across, 0.12));
    float up = clamp(0.5 - p.y / h.y * 0.5, 0.0, 1.0); // 1 at the top
    lens = mix(lens, vec3(1.0), 0.08 + 0.10 * (1.0 - dark) + 0.30 * tall * up * up + 0.10 * tall);

    // The light slides along the rim as the knob moves
    float turn = 0.9 * speed + 0.35 * life * sin(place * 0.045 + time * 1.3);
    float facing = dot(n, normalize(vec2(-0.45 - turn, -1.0)));
    float line = smoothstep(-2.4, -0.6, d);
    float light = line * (0.25 + 0.75 * max(facing, 0.0) + 0.5 * max(-facing, 0.0)) + 0.35 * edge * edge * max(facing, 0.0);
    lens = mix(lens, vec3(1.0), clamp(light, 0.0, 1.0));
    lens *= 1.0 - mix(0.24, 0.16, dark) * smoothstep(0.55, 1.0, edge) * (1.0 - line) * (1.0 - max(facing, 0.0));

    // The light gathers at the end in front, and a glint crosses the lens
    float front = max(n.x * speed, 0.0);
    float glint = (p.x + p.y * 0.6) / h.x - 1.7 * sin(place * 0.035 + time * 1.1);
    lens += edge * edge * (1.0 - 0.6 * line) * (0.05 * life + 0.22 * front)
        + exp(-glint * glint * 14.0) * (0.09 * life + 0.10 * rush) * (1.0 - edge * 0.5);
    lens = clamp(lens, 0.0, 1.0);

    vec3 solid = vec3(1.0) - 0.05 * smoothstep(0.2, 1.0, p.y / r);
    vec3 body = mix(solid, lens, glass);

    float drop = capsule(p - vec2(0.0, 1.0 + glass * 1.5), h);
    float t = clamp(1.0 - drop / (pad - 2.5), 0.0, 1.0);
    float shadow = t * t * mix(0.2, 0.3, glass);
    float outline = 0.12 * clamp(1.0 - abs(d), 0.0, 1.0) * (1.0 - glass * 0.5);
    fragColor = vec4(body * inside * (1.0 - outline), inside + shadow * (1.0 - inside)) * qt_Opacity;
}
