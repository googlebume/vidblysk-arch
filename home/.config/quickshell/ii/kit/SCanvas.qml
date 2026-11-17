import QtQuick
import "SShapeMath.js" as M

/**
 * Canvas { context, size in … }. `renderer: (context, size, date) => { … }` gets a small GraphicsContext:
 * fill(path, color), stroke(path, color, width, dash), draw(text or image, x, y), clip(path), translate, rotate, scale, opacity, blendMode, layer(f).
 * A path is made by context.path(p => p.addEllipse(…)). For motion put it in STimelineView and pass `date`.
 */
Canvas {
    id: root
    property var renderer: (context, size, date) => {}
    property var date: null
    property bool opaque: false
    property string label
    property int frames: 0 // How many times it was drawn
    renderStrategy: Canvas.Cooperative
    Accessible.role: Accessible.Graphic
    Accessible.name: label
    readonly property string look: `${Theme.dark}${Theme.increaseContrast}${Theme.accent}`
    onLookChanged: requestPaint()
    onDateChanged: if (visible) requestPaint()
    onRendererChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    onPaint: {
        const c = getContext("2d");
        c.reset();
        if (opaque) { c.fillStyle = Theme.groupedBg; c.fillRect(0, 0, width, height); }
        const trace = path => { c.beginPath(); for (const k of path) k[0] === "M" ? c.moveTo(k[1], k[2]) : k[0] === "L" ? c.lineTo(k[1], k[2]) : k[0] === "C" ? c.bezierCurveTo(k[1], k[2], k[3], k[4], k[5], k[6]) : c.closePath(); };
        const names = ({ plusLighter: "lighter", normal: "source-over", destinationOut: "destination-out", destinationOver: "destination-over", sourceAtop: "source-atop", multiply: "multiply", screen: "screen" });
        const context = {
            path: f => M.make(f),
            fill: (path, color) => { trace(path); c.fillStyle = color; c.fill(); },
            stroke: (path, color, w = 1, dash = []) => { trace(path); c.strokeStyle = color; c.lineWidth = w; c.lineCap = "round"; c.lineJoin = "round"; c.setLineDash(dash.map(v => v / w)); c.stroke(); },
            draw: (what, x, y, color = Theme.label, size = Theme.textSize("body")) => {
                if (typeof what !== "string") return c.drawImage(what, x, y);
                c.font = `${size}px "${Theme.fontFamily}"`; c.fillStyle = color; c.textAlign = "center"; c.textBaseline = "middle"; c.fillText(what, x, y);
            },
            clip: path => { trace(path); c.clip(); },
            translate: (x, y) => c.translate(x, y), rotate: degrees => c.rotate(degrees * Math.PI / 180), scale: (x, y) => c.scale(x, y),
            layer: f => { c.save(); f(context); c.restore(); },
            set opacity(v) { c.globalAlpha = v; }, set blendMode(v) { c.globalCompositeOperation = names[v] ?? "source-over"; },
            raw: c
        };
        renderer(context, Qt.size(width, height), date);
        frames++;
    }
}
