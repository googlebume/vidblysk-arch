import QtQuick
import "SShapeMath.js" as M

/** ContainerRelativeShape, ConcentricRectangle: the corner follows the nearest parent that has a radius (.containerShape) */
SShape {
    id: root
    property Item container: { for (let p = parent; p; p = p.parent) if (p.cornerRadius !== undefined || p.radius > 0) return p; return null; }
    property real minimumRadius: 0 // .concentric(minimum:)
    property string cornerStyle: "continuous"
    readonly property real gap: { x; y; width; height; if (!container) return 0; const p = mapToItem(container, 0, 0); return Math.max(0, Math.min(p.x, p.y, container.width - p.x - width, container.height - p.y - height)); }
    readonly property real cornerRadius: Math.max(minimumRadius, container ? Theme.concentric(container.cornerRadius ?? container.radius, gap) : 0)
    outline: (w, h, inset) => { const r = Math.max(0, cornerRadius - inset); return M.roundedRect(w, h, [r, r, r, r], cornerStyle === "continuous"); }
}
