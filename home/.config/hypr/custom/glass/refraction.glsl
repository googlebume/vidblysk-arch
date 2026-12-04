// Liquid Glass: the blurred background is bent by the shape of the surface. apply.sh puts this into surface.frag of Hyprland.
// Used only with render:use_shader_blur_blend, so with refraction off everything is drawn as in stock Hyprland.
// The shape comes from the alpha of the surface itself: a panel ends where alpha drops below ignore_alpha,
// a control is a small step up from the panel. Nothing moves by itself, so a still screen costs nothing.
#if USE_BLUR && USE_RGBA && !USE_MOTION_BLUR
// apply.sh puts the sliders of the settings here: “Blur strength”, “Refraction” and “Edge light”
const float BLUR          = 1.0;
const float BEND          = 1.0;
const float GLOW          = 1.0;
const float STRENGTH      = BLUR * BEND;
const float EDGE_WIDTH    = 36.0; // px, curved band along the edge of a panel
const float EDGE_BEND     = 104.0 * STRENGTH; // px, how far the background moves at the very edge
const float CONTROL_WIDTH = 13.0; // px, the same for buttons and cards on the panel
const float CONTROL_BEND  = 38.0 * STRENGTH;
const float PRESS_BEND    = 0.8;  // A pressed button is thicker glass and bends more, most of all next to the pointer
const float LIGHT         = 0.38 * GLOW * sqrt(BLUR); // Lit from the top left, darker on the other side
const float SHEEN         = 0.05 * GLOW; // White light along the edge
const int   RAYS          = 16;

// The Dock has a blur of its own. Hyprland has one for all surfaces, so its strength comes in the fraction of ignore_alpha, see dock_rule in
// apple.lua. Only the blurred background is given here, so 0 to 1 mixes it with the sharp one below. -1: not the Dock
float ownBlur() {
#if USE_DISCARD && !USE_ROUNDING
    float mark = fract(discardAlphaValue * 255.0);
    if (discardAlpha && discardAlphaValue < 0.3525 && mark > 0.295 && mark < 0.705)
        return clamp((mark - 0.3) / 0.4, 0.0, 1.0);
#endif
    return -1.0;
}

// Clear glass is weaker than a shadow. A shadow is pure black, and glass never is
float glassAlpha(vec2 uv) {
    vec4 c = texture(tex, clamp(uv, vec2(0.0), vec2(1.0)));
    return ownBlur() >= 0.0 && c.a < 0.35 && max(c.r, max(c.g, c.b)) < 0.002 ? 0.0 : c.a;
}

// Both vectors point outward, length 0 (flat) to 1 (the very edge)
void glassShape(vec2 px, float here, float edgeAlpha, out vec2 edge, out vec2 control, out float press) {
    vec2  outward = vec2(0.0);
    vec2  slope   = vec2(0.0);
    float nearest = EDGE_WIDTH;
    press = 0.0;
    float grain   = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))); // Turns steps between rays into fine grain
    for (int i = 0; i < RAYS; i++) {
        float a   = (float(i) + 0.5) * 6.2831853 / float(RAYS);
        vec2  dir = vec2(cos(a), sin(a));
        if (glassAlpha(v_texcoord + dir * EDGE_WIDTH * px) <= edgeAlpha) {
            float lo = 0.0, hi = EDGE_WIDTH;
            for (int k = 0; k < 5; k++) {
                float mid = (lo + hi) * 0.5;
                if (glassAlpha(v_texcoord + dir * mid * px) <= edgeAlpha) hi = mid; else lo = mid;
            }
            float t = 1.0 - hi / EDGE_WIDTH;
            outward += dir * t * t;
            nearest = min(nearest, hi);
        }
        // Only a small step down is the end of a control. Text and icons are big steps, the edge of the panel is counted above
        float reach = CONTROL_WIDTH * (0.12 + 0.88 * fract(float(i) * 0.618034 + grain));
        float side  = glassAlpha(v_texcoord + dir * reach * px);
        float down  = here - side;
        if (side > edgeAlpha && down < 0.45) {
            slope += dir * smoothstep(0.012, 0.045, down);
            press = max(press, smoothstep(0.06, 0.12, down) * smoothstep(0.45, 0.30, down));
        }
    }
#if USE_ROUNDING
    // A window ends where Hyprland rounds it, not where its texture does
    if (radius > 0.0) {
        vec2  p = gl_FragCoord.xy - topLeft - fullSize * 0.5;
        vec2  q = abs(p) - fullSize * 0.5 + radius;
        float d = radius - length(max(q, 0.0)) - min(max(q.x, q.y), 0.0);
        if (d < nearest) {
            vec2 n  = q.x > 0.0 && q.y > 0.0 ? normalize(q) : (q.x > q.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
            outward = n * sign(p) * sign(vec2(dFdx(v_texcoord.x), dFdy(v_texcoord.y)));
            nearest = max(d, 0.0);
        }
    }
#endif
    float t = 1.0 - nearest / EDGE_WIDTH;
    edge    = dot(outward, outward) > 1e-6 ? normalize(outward) * (1.0 - sqrt(max(1.0 - t * t, 0.0))) : vec2(0.0); // Profile of a round edge
    press  *= max(1.0 - 4.0 * length(edge), 0.0); // The light on the edge of the panel is not a button
    control = slope * 3.0 / float(RAYS);
    control /= max(1.0, length(control));
}

vec4 glassBackdrop(vec2 uv, float alphaHere) {
    vec2 px = fwidth(v_texcoord);
#if USE_DISCARD
    bool  hasLimit  = discardAlpha;
    float edgeAlpha = discardAlpha ? discardAlphaValue : 0.35;
#else
    bool  hasLimit  = false;
    float edgeAlpha = 0.35;
#endif
    float here = glassAlpha(v_texcoord);
    float own  = ownBlur();
    if (own >= 0.0 && here <= edgeAlpha)
        return vec4(0.0);
#if !USE_ROUNDING
    // The lock screen has no ignore_alpha: outside its glass the background, with the clock, stays as it is
    if (!hasLimit && here <= edgeAlpha)
        return vec4(0.0);
#endif
    // 2.41 marks windows without refraction, see the terminal in apple.lua
    if (alphaHere > 0.99 || here <= edgeAlpha || abs(roundingPower - 2.41) < 0.004)
        return texture(blurredBG, uv);

    vec2  edge, control;
    float press;
    glassShape(px, here, edgeAlpha, edge, control, press);
    if (own >= 0.0 && edgeAlpha < 0.1)
        control = vec2(0.0); // On glass this clear the soft edge of every icon would look like a button
    vec2 relief = edge + control * (1.0 - length(edge)) * 0.6;
    // The very edge of the Dock bends the light at any blur, or clear glass would be only a film
    float share = own < 0.0 ? 1.0 : mix(smoothstep(0.4, 0.9, length(edge)), 1.0, own);
    if (dot(relief, relief) < 1e-5)
        return texture(blurredBG, uv) * share;

    vec2 shift = -(edge * EDGE_BEND + control * CONTROL_BEND * (1.0 + PRESS_BEND * press)) * px * uvSize;
    vec4 color = texture(blurredBG, uv + shift);

    // Thick glass also mirrors the inside of the panel in its edge
    float depth  = length(edge);
    vec3  mirror = texture(blurredBG, uv - edge * EDGE_BEND * 2.6 * px * uvSize).rgb;
    color.rgb    = mix(color.rgb, max(color.rgb, mirror), 0.55 * smoothstep(0.30, 0.95, depth));

    color.rgb   *= 1.0 + LIGHT * dot(relief, vec2(-0.45, -0.89));
    color.rgb   += SHEEN * min(length(relief), 1.0);
    color.rgb    = clamp(color.rgb, 0.0, 1.0);
    return color * share;
}
#else
#define glassBackdrop(uv, alphaHere) texture(blurredBG, uv)
#endif

