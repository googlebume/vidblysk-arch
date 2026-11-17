import QtQuick
import QtQuick.Shapes

/** An arc with round ends, of one color or of a gradient along it. For SProgressView, SGauge and SActivityRings. Angles are clockwise from the top */
Item {
    id: root
    property real from: 0
    property real sweep: 360
    property real thickness: 4
    property color color: Theme.accent
    property var colors: [] // Along `gradientSweep`, instead of `color`
    property real gradientSweep: sweep
    readonly property real r: (Math.min(width, height) - thickness) / 2
    readonly property real cap: r > 0 ? thickness / 2 / r * 180 / Math.PI : 0 // The round ends reach over the arc
    readonly property bool closed: sweep >= 359.9

    function sample(t: real): color {
        const list = colors.length ? colors : [color, color], at = Math.max(0, Math.min(1, t)) * (list.length - 1), i = Math.min(list.length - 2, Math.floor(at));
        return list.length === 1 ? list[0] : Theme.mix(Qt.color(list[i]), Qt.color(list[i + 1]), at - i);
    }
    function outline(): string {
        if (r <= 0 || sweep < 0.01) return "";
        const cx = width / 2, cy = height / 2, out = r + thickness / 2, inn = r - thickness / 2, half = thickness / 2;
        const p = (radius, deg) => { const a = (deg - 90) * Math.PI / 180; return `${cx + radius * Math.cos(a)} ${cy + radius * Math.sin(a)}`; };
        if (closed) return [out, inn].map(q => `M ${p(q, 0)} A ${q} ${q} 0 0 1 ${p(q, 180)} A ${q} ${q} 0 0 1 ${p(q, 360)} Z`).join(" ");
        const end = from + sweep, large = sweep > 180 ? 1 : 0;
        return `M ${p(out, from)} A ${out} ${out} 0 ${large} 1 ${p(out, end)} A ${half} ${half} 0 0 1 ${p(inn, end)} A ${inn} ${inn} 0 ${large} 0 ${p(inn, from)} A ${half} ${half} 0 0 1 ${p(out, from)} Z`;
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            strokeWidth: -1
            fillRule: ShapePath.OddEvenFill
            fillColor: root.color
            fillGradient: root.colors.length ? conical : null
            PathSvg { path: root.outline() }
        }
    }
    ConicalGradient { // Goes against the clock, so the last color is first
        id: conical
        readonly property real part: root.gradientSweep / 360
        readonly property real shift: Math.min(root.cap / 360, Math.max(0, (1 - part) / 2))
        readonly property real free: 360 - root.gradientSweep - shift * 360 // Left before the start
        centerX: root.width / 2
        centerY: root.height / 2
        angle: 90 - (root.from + root.gradientSweep) - shift * 360 + Math.max(0, root.cap - free) // The first color covers the round start
        GradientStop { position: 0; color: root.sample(1) }
        GradientStop { position: conical.shift; color: root.sample(1) }
        GradientStop { position: conical.shift + conical.part * 0.2; color: root.sample(0.8) }
        GradientStop { position: conical.shift + conical.part * 0.4; color: root.sample(0.6) }
        GradientStop { position: conical.shift + conical.part * 0.6; color: root.sample(0.4) }
        GradientStop { position: conical.shift + conical.part * 0.8; color: root.sample(0.2) }
        GradientStop { position: Math.min(1, conical.shift + conical.part); color: root.sample(0) }
    }
}
