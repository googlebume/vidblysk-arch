import QtQuick
import "SShapeMath.js" as M

/** Rectangle() */
SShape {
    outline: (w, h) => M.roundedRect(w, h, [0, 0, 0, 0], false)
}
