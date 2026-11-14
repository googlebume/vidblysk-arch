import QtQuick
import "SShapeMath.js" as M

/** RoundedRectangle(cornerRadius:style:). continuous is the squircle of Apple, not a circle at the corner */
SShape {
    property real cornerRadius: 20
    property string cornerStyle: "continuous" // continuous, circular
    outline: (w, h, inset) => { const r = Math.max(0, cornerRadius - inset); return M.roundedRect(w, h, [r, r, r, r], cornerStyle === "continuous"); }
}
