import QtQuick
import "SShapeMath.js" as M

/** a.union(b), .intersection, .subtracting, .symmetricDifference, .lineIntersection, .lineSubtraction. Both shapes keep their place in the parent */
SShape {
    property SShape a
    property SShape b
    property string operation: "union"
    outline: (w, h) => !a || !b ? [] : M.combine(M.transform(a.commands, [1, 0, 0, 1, a.x - x, a.y - y]), M.transform(b.commands, [1, 0, 0, 1, b.x - x, b.y - y]), operation)
}
