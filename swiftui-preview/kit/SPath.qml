import QtQuick
import "SShapeMath.js" as M

/** Path { path in … }: draw: (path, w, h) => { path.move(0, 0); path.addLine(w, h) }. Or an SVG-like list in `outline` */
SShape {
    property var draw: (path, w, h) => {}
    outline: (w, h) => M.make(p => draw(p, w, h))
}
