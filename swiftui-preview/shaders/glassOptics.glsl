// What makes glass look like glass. Shared by all the glass shaders through #include, no uniforms here.
// d: distance to the outline, < 0 inside. n: its direction. deep: width of the thick rim, px.
float bright(vec3 c) { return dot(pow(max(c, 0.0), vec3(2.2)), vec3(0.2126, 0.7152, 0.0722)); } // Linear, as WCAG counts it
float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
float rimOf(float d, float deep) { return clamp(1.0 + d / deep, 0.0, 1.0); }
// The slope of a round edge: nearly flat inside, steep at the outline. The picture turns over there, as in a thick lens
float lensOf(float x) { return 1.0 - sqrt(max(1.0 - x * x, 0.0)); }

// Keeps a label readable without a gray plate: only the brightness moves, the color of the scene stays.
// Dark theme, white label: at most 0.13 of brightness. Light theme, black label: at least 0.35. Both are over 4.5:1
vec3 adapt(vec3 c, float dark, float cap) {
    c = max(mix(vec3(luma(c)), c, 1.08), 0.0);
    float l = bright(c);
    float down = min(cap / (l + cap * 0.55), 1.2);
    vec3 night = c * pow(down, 0.4545);
    float g = luma(c), h = max(0.3 - abs(g - 0.66), 0.0) / 0.3, up = max(g, 0.66) + h * h * 0.075;
    vec3 lit = min(c * min(up / max(g, 0.02), 1.55), 1.0); // First more light, then white: a dark scene keeps its color
    float m = luma(lit);
    vec3 day = mix(lit, vec3(1.0), clamp((up - m) / max(1.0 - m, 0.02), 0.0, 1.0));
    return mix(day, night, dark);
}
// tint: premultiplied. The scene stays visible in it as light and shade
vec3 stain(vec3 c, vec3 raw, vec4 tint) {
    if (tint.a <= 0.003) return c;
    vec3 t = tint.rgb / tint.a;
    float black = step(0.3, bright(t)); // Its label is black, see Theme.onColor
    float shade = mix(mix(0.66, 1.04, smoothstep(0.0, 0.85, luma(raw))), mix(0.9, 1.16, smoothstep(0.0, 0.9, luma(raw))), black);
    return mix(c, min(mix(t, raw, 0.1) * shade, 1.0), tint.a);
}
// Edge light, inner shadow and the light of the pointer. raw: what is behind here
vec3 shine(vec3 c, vec3 raw, float d, vec2 n, float deep, float rim, float dark, vec2 toPointer, float reach, float glow, vec2 tilt) {
    float x = rimOf(d, deep);
    vec2 sun = normalize(vec2(-0.45, -1.0) - tilt * 0.9); // A pressed glass leans, so its light moves
    float facing = dot(n, sun);
    float side = 0.24 + 0.86 * pow(max(facing, 0.0), 1.4) + 0.5 * pow(max(-facing, 0.0), 2.0);
    // Thick edge: darker where the light does not come in, a soft inner reflection where it does
    c *= 1.0 - x * x * x * mix(0.05, 0.13, dark) * (0.6 - 0.4 * facing);
    float light = luma(raw);
    vec3 white = mix(vec3(1.0), min(raw * 1.5 + 0.25, 1.0), 0.35); // Takes the color of the scene
    float line = clamp(d + 1.7, 0.0, 1.0);
    c = mix(c, white, clamp((line * side + exp(d / 3.6) * 0.17 * side + 0.09 * smoothstep(0.35, 1.0, x) * max(facing, 0.0)) * rim, 0.0, 1.0));
    c *= 1.0 - clamp(d + 1.1, 0.0, 1.0) * 0.17 * smoothstep(0.55, 0.95, light) * (1.0 - dark); // White on white: a thin dark line
    if (glow > 0.0) {
        float far = dot(toPointer, toPointer) / (reach * reach), near = exp(-far), wide = exp(-far * 0.3);
        float lit = (line + exp(d / 4.0) * 0.32 + exp(-pow((d + deep * 0.6) / (deep * 0.3), 2.0)) * 0.1) * (0.2 * wide + 0.8 * near) * 0.72 + 0.05 * near;
        c = mix(c, white, clamp(lit * glow * mix(0.55, 0.85, rim), 0.0, 1.0));
    }
    return c;
}
