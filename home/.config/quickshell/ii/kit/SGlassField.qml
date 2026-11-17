import QtQuick

/**
 * Draws up to 16 pieces as one body of glass: nearer than about `melt` / 2 they flow together. The renderer of SGlassContainer,
 * SGlassMorph and of the banners. It moves nothing itself.
 *   pieces: [{ box: [left, top, right, bottom], radius, tint, sticky: 1, flow: [strainX, strainY, waveX, waveY] }], in own coordinates
 *   arrow: { x, y, dx, dy, length } or null
 */
Item {
    id: root
    property var pieces: []
    property real melt: 40
    property Item backdrop: null
    property real blurRadius: 14
    property real solid: Theme.reduceTransparency || Theme.increaseContrast || backdrop === null ? 1 : 0 // Between 0 and 1 the glass gets thick
    property color plain: Theme.raisedBg // Color of the solid body
    property bool opaque: false // Solid on purpose: Theme.glassFill does not count
    property real fill: backdrop === null && !opaque ? Theme.glassFillThick : 1 // Without a backdrop, see Theme.glassFill
    property real body: Theme.dark ? 0.06 : 0.1 // How much of the color of a surface it has: more for large ones
    property real depth: 18 // Of the shadow
    property real shadow: 1
    property var arrow: null
    property vector4d press: Qt.vector4d(0, 0, 1, 0) // x, y, reach, strength
    property bool follows: true // The edge light runs after the pointer
    property bool live: true
    readonly property real pad: 24 + depth * 2.2 // Room for the shadow and for swelling
    readonly property int limit: 16

    function columns(rows: var): matrix4x4 {
        const r = i => rows[i] ?? [0, 0, 0, 0];
        return Qt.matrix4x4(r(0)[0], r(1)[0], r(2)[0], r(3)[0], r(0)[1], r(1)[1], r(2)[1], r(3)[1], r(0)[2], r(1)[2], r(2)[2], r(3)[2], r(0)[3], r(1)[3], r(2)[3], r(3)[3]);
    }
    SGlassBackdrop {
        id: blurred
        anchors.fill: glass
        wanted: root.solid < 1 && root.visible && root.opacity > 0
        backdrop: root.backdrop
        blurRadius: root.blurRadius * Theme.glassBlur
        live: root.live
    }
    SGlassLight { id: pointer; anchors.fill: parent; flows: root.follows && Theme.liquidGlass && root.visible && root.solid < 1; margin: 30 }
    ShaderEffect {
        id: glass
        anchors.fill: parent
        anchors.margins: -root.pad
        visible: root.pieces.length > 0
        readonly property real pad: root.pad
        readonly property var under: blurred
        readonly property var sharp: blurred.sharp
        readonly property real count: Math.min(root.limit, root.pieces.length)
        readonly property real melt: root.melt
        readonly property real bend: Theme.reduceMotion || !Theme.liquid ? 0 : 26 * Theme.glassBend
        readonly property real rim: Math.min(1.5, (Theme.dark ? 0.62 : 0.9) * Theme.glassRim)
        readonly property real dark: Theme.dark ? 1 : 0
        readonly property real cap: 0.14
        readonly property real crisp: 0.75
        readonly property real solid: root.solid
        readonly property real fill: root.fill
        readonly property real glow: pointer.glow
        readonly property point point: Qt.point(pointer.point.x + pad, pointer.point.y + pad)
        readonly property real deepness: root.depth
        readonly property size size: Qt.size(width, height)
        readonly property color veil: Qt.alpha(Theme.raisedBg, root.body)
        readonly property color plain: root.plain
        readonly property color outline: Theme.increaseContrast ? Theme.controlBorder : Theme.separator
        readonly property color shade: Qt.alpha(Theme.shadow, (Theme.dark ? 0.26 : 0.14) * root.shadow)
        readonly property vector4d light: Qt.vector4d(root.press.x + pad, root.press.y + pad, root.press.z, root.press.w * (Theme.dark ? 0.5 : 0.7))
        readonly property real tip: root.arrow?.length ?? 0
        readonly property vector4d arrow: Qt.vector4d((root.arrow?.x ?? 0) + pad, (root.arrow?.y ?? 0) + pad, root.arrow?.dx ?? 0, root.arrow?.dy ?? 1)
        readonly property var boxes: root.pieces.map(p => [(p.box[0] + p.box[2]) / 2 + pad, (p.box[1] + p.box[3]) / 2 + pad, (p.box[2] - p.box[0]) / 2, (p.box[3] - p.box[1]) / 2])
        readonly property var colors: root.pieces.map(p => { const c = p.tint, a = c ? c.a * (root.solid === 1 ? 1 : 0.86) : 0; return a > 0 ? [c.r * a, c.g * a, c.b * a, a] : [0, 0, 0, 0]; })
        readonly property var infos: root.pieces.map(p => [p.radius, p.sticky ?? 1, 0, 0])
        readonly property var flows: root.pieces.map(p => p.flow ?? [0, 0, 0, 0])
        readonly property matrix4x4 boxesA: root.columns(boxes.slice(0, 4))
        readonly property matrix4x4 boxesB: root.columns(boxes.slice(4, 8))
        readonly property matrix4x4 boxesC: root.columns(boxes.slice(8, 12))
        readonly property matrix4x4 boxesD: root.columns(boxes.slice(12, 16))
        readonly property matrix4x4 colorsA: root.columns(colors.slice(0, 4))
        readonly property matrix4x4 colorsB: root.columns(colors.slice(4, 8))
        readonly property matrix4x4 colorsC: root.columns(colors.slice(8, 12))
        readonly property matrix4x4 colorsD: root.columns(colors.slice(12, 16))
        readonly property matrix4x4 infosA: root.columns(infos.slice(0, 4))
        readonly property matrix4x4 infosB: root.columns(infos.slice(4, 8))
        readonly property matrix4x4 infosC: root.columns(infos.slice(8, 12))
        readonly property matrix4x4 infosD: root.columns(infos.slice(12, 16))
        readonly property matrix4x4 flowsA: root.columns(flows.slice(0, 4))
        readonly property matrix4x4 flowsB: root.columns(flows.slice(4, 8))
        readonly property matrix4x4 flowsC: root.columns(flows.slice(8, 12))
        readonly property matrix4x4 flowsD: root.columns(flows.slice(12, 16))
        fragmentShader: Qt.resolvedUrl("../shaders/glassField.frag.qsb")
    }
}
