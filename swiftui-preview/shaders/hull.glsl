// A surface shared by several buttons goes along with the one that is pulled: the union of its own rounded box
// with one or two others. Soft where the outlines cross, exact where they run together, so nothing swells at rest.
vec3 boxAt(vec2 p, vec4 b, float r) { // Distance and its direction
    r = min(r, min(b.z, b.w));
    vec2 to = p - b.xy, q = abs(to) - b.zw + r, side = to / (abs(to) + 1.5);
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    return vec3(d, side * normalize(max(q.x, q.y) > 0.0 ? max(q, 0.0) + 1e-4 : exp((q - max(q.x, q.y)) / 5.0)));
}
vec3 unite(vec3 a, vec3 b, float soft) {
    float k = soft * clamp(0.5 - 0.5 * dot(a.yz, b.yz), 0.0, 1.0) + 0.001, h = max(k - abs(a.x - b.x), 0.0) / k;
    return vec3(min(a.x, b.x) - h * h * k * 0.25, a.x < b.x ? a.yz : b.yz);
}
// info: radius and softness of the first, of the second. A box of no size is not there
float hullAt(vec2 p, vec4 own, float r, vec4 a, vec4 b, vec4 info) {
    vec3 d = boxAt(p, own, r);
    if (a.z > 0.5) d = unite(d, boxAt(p, a, info.x), info.y);
    if (b.z > 0.5) d = unite(d, boxAt(p, b, info.z), info.w);
    return d.x;
}
