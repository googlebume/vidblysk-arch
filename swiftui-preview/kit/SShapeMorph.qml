import QtQuick
import "SShapeMath.js" as M

/** One shape turns into another: from and to are `outline` functions, progress may go past 0 and 1 with a spring */
SShape {
    property var from: (w, h) => M.ellipse(w, h)
    property var to: (w, h) => M.roundedRect(w, h, [0, 0, 0, 0], false)
    property real progress: 0
    readonly property var matched: width > 0 && height > 0 ? M.pair(from(width, height, 0), to(width, height, 0), 240) : [[], []]
    outline: () => M.between(matched, progress)
}
