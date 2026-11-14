#version 440
// Mesh gradient: a fine grid is bent through the control points with Catmull-Rom, colors go along the same way.
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec4 tone;
layout(location = 1) out vec2 at;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float columns;
    float rows;
    float smoothColors;
    float radius;
    vec2 size;
    mat4 px;   // Up to 4 x 4 points, [row][column]
    mat4 py;
    mat4 red;
    mat4 green;
    mat4 blue;
};
float pick(mat4 m, float r, float c) { return m[int(c)][int(r)]; }
float knot(mat4 m, float r, float c) { // Past an edge the grid goes straight on
    float mr = rows - 1.0, mc = columns - 1.0, rr = clamp(r, 0.0, mr), cc = clamp(c, 0.0, mc);
    float v = pick(m, rr, cc);
    if (r != rr) v += v - pick(m, r < 0.0 ? min(1.0, mr) : max(mr - 1.0, 0.0), cc);
    else if (c != cc) v += v - pick(m, rr, c < 0.0 ? min(1.0, mc) : max(mc - 1.0, 0.0));
    return v;
}
vec4 weights(float t) { float a = t * t, b = a * t; return 0.5 * vec4(-b + 2.0 * a - t, 3.0 * b - 5.0 * a + 2.0, -3.0 * b + 4.0 * a + t, b - a); }
float bend(mat4 m, vec2 cell, vec2 f) {
    vec4 wx = weights(f.x), wy = weights(f.y);
    float s = 0.0;
    for (int j = 0; j < 4; j++) for (int i = 0; i < 4; i++) s += wx[i] * wy[j] * knot(m, cell.y + float(j) - 1.0, cell.x + float(i) - 1.0);
    return s;
}
float blend(mat4 m, vec2 cell, vec2 f) {
    if (smoothColors > 0.5) f = f * f * (3.0 - 2.0 * f);
    return mix(mix(pick(m, cell.y, cell.x), pick(m, cell.y, cell.x + 1.0), f.x), mix(pick(m, cell.y + 1.0, cell.x), pick(m, cell.y + 1.0, cell.x + 1.0), f.x), f.y);
}
void main() {
    vec2 g = qt_MultiTexCoord0 * vec2(columns - 1.0, rows - 1.0), cell = min(floor(g), vec2(columns - 2.0, rows - 2.0)), f = g - cell;
    vec2 p = vec2(bend(px, cell, f), bend(py, cell, f)) * size;
    at = p;
    tone = vec4(blend(red, cell, f), blend(green, cell, f), blend(blue, cell, f), 1.0);
    gl_Position = qt_Matrix * vec4(p, 0.0, 1.0);
}
