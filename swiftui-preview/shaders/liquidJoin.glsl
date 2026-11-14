// Neck of water between a pressed control and up to 12 neighbours: the smooth union of two rounded boxes near a focus.
// Included after the uniforms: joints, boxesA…C (center, half size), infosA…C (focus, thickness, radius).
float roundBox(vec2 p, vec4 b, float r) {
    r = min(r, min(b.z, b.w));
    vec2 q = abs(p - b.xy) - b.zw + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
vec4 pick(int i, mat4 a, mat4 b, mat4 c) { return i < 4 ? a[i] : i < 8 ? b[i - 4] : c[i - 8]; }
// half: half height of the pressed one. Returns how much deeper the common outline is than the nearer of both
float gain(vec2 p, float own, float other, vec4 b, vec4 info, float tall) {
    float m = min(tall, b.w), reach = clamp(m * 1.7, 16.0, 44.0);
    vec2 to = p - info.xy;
    float k = info.z * exp(-dot(to, to) / (reach * reach));
    float h = max(k - abs(own - other), 0.0) / max(k, 0.001);
    return h * h * k * 0.25;
}
