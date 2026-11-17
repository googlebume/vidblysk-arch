.pragma library
// Colors as text, the way of the web: #RRGGBBAA. Qt puts the alpha first.
function hex(c) {
    const byte = v => Math.round(v * 255).toString(16).padStart(2, "0");
    return ("#" + byte(c.r) + byte(c.g) + byte(c.b) + (Math.round(c.a * 255) < 255 ? byte(c.a) : "")).toUpperCase();
}
/** [r, g, b, a or null] from 0 to 1, or null when it is not a color */
function parse(text) {
    let s = text.trim().replace(/^#/, "");
    if (/^[0-9a-f]{3}$/i.test(s)) s = s.replace(/./g, "$&$&");
    if (!/^[0-9a-f]{6}([0-9a-f]{2})?$/i.test(s)) return null;
    const v = i => parseInt(s.substr(i, 2), 16) / 255;
    return [v(0), v(2), v(4), s.length === 8 ? v(6) : null];
}
