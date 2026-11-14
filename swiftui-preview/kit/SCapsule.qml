import QtQuick
import "SShapeMath.js" as M

/** Capsule() */
SShape {
    outline: (w, h) => { const r = Math.min(w, h) / 2; return M.roundedRect(w, h, [r, r, r, r], false); }
}
