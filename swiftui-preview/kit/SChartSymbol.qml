import QtQuick
import QtQuick.Shapes

/** ChartSymbolShape. A ring in the color of the surface keeps it readable over lines. */
Item {
    id: root
    property string symbol: "circle"
    property real size: 8
    property color color: Theme.accent
    property color ring: "transparent"
    readonly property bool strokes: symbol === "plus" || symbol === "cross" || symbol === "asterisk"
    readonly property string path: {
        const r = size / 2 * (symbol === "square" ? 0.88 : symbol === "circle" ? 1 : 1.18), c = size / 2;
        const ring = (n, turn) => Array.from({ length: n }, (_, i) => `${i ? "L" : "M"}${c + r * Math.sin((i / n + turn) * 2 * Math.PI)} ${c - r * Math.cos((i / n + turn) * 2 * Math.PI)}`).join("") + "Z";
        const spokes = (n, turn) => Array.from({ length: n }, (_, i) => { const a = (i / n + turn) * Math.PI; return `M${c - r * 0.9 * Math.sin(a)} ${c + r * 0.9 * Math.cos(a)}L${c + r * 0.9 * Math.sin(a)} ${c - r * 0.9 * Math.cos(a)}`; }).join("");
        return symbol === "square" ? `M${c - r} ${c - r}H${c + r}V${c + r}H${c - r}Z` : symbol === "triangle" ? ring(3, 0) : symbol === "diamond" ? ring(4, 0) : symbol === "pentagon" ? ring(5, 0)
            : symbol === "plus" ? spokes(2, 0) : symbol === "cross" ? spokes(2, 0.25) : symbol === "asterisk" ? spokes(3, 0) : "";
    }
    width: size; height: size
    Rectangle { visible: root.symbol === "circle"; anchors.fill: parent; anchors.margins: -border.width; radius: width / 2; color: root.color; border.width: root.ring.a > 0 ? 1.5 : 0; border.color: root.ring }
    Shape {
        visible: root.symbol !== "circle"
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: root.strokes ? root.size * 0.26 + 3 : 3; strokeColor: root.ring.a > 0 ? root.ring : "transparent"; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathSvg { path: root.path } }
        ShapePath { strokeWidth: root.strokes ? root.size * 0.26 : -1; strokeColor: root.color; fillColor: root.strokes ? "transparent" : root.color; capStyle: ShapePath.RoundCap; PathSvg { path: root.path } }
    }
}
