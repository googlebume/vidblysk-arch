import QtQuick
import "SShapeMath.js" as M

/** Ellipse() */
SShape {
    outline: (w, h) => M.ellipse(w, h)
}
