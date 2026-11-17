import QtQuick
import "SShapeMath.js" as M

/** Circle(): the largest one that fits, in the middle */
SShape {
    outline: (w, h) => { const d = Math.min(w, h); return M.transform(M.ellipse(d, d), [1, 0, 0, 1, (w - d) / 2, (h - d) / 2]); }
}
