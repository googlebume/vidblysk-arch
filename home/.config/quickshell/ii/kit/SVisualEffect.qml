import QtQuick
import QtQuick.Effects

/**
 * .brightness, .contrast, .saturation, .hueRotation, .grayscale, .colorInvert, .colorMultiply, .luminanceToAlpha, .blur, ColorMatrix.
 * Children go inside. The order is fixed: hue, saturation, grayscale, contrast, brightness, invert, multiply, own matrix, blur.
 */
Item {
    id: root
    default property alias content: holder.data
    property real blur: 0 // px
    property real brightness: 0
    property real contrast: 1
    property real saturation: 1
    property real grayscale: 0
    property real hueRotation: 0 // Degrees
    property real invert: 0 // 0..1
    property color multiply: "white"
    property bool luminanceToAlpha: false
    property var colorMatrix: null // 20 numbers: four rows of r, g, b, a, offset
    readonly property bool active: blur > 0 || luminanceToAlpha || !identity
    readonly property var product: {
        let m = [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0];
        const then = b => { const o = []; for (let r = 0; r < 4; r++) for (let c = 0; c < 5; c++) { let v = c === 4 ? b[r * 5 + 4] : 0; for (let k = 0; k < 4; k++) v += b[r * 5 + k] * m[k * 5 + c]; o.push(v); } m = o; };
        const mono = s => { const l = [0.2126, 0.7152, 0.0722], o = []; for (let r = 0; r < 3; r++) o.push(...l.map((v, c) => v * (1 - s) + (r === c ? s : 0)), 0, 0); return o.concat([0, 0, 0, 1, 0]); };
        const flat = (k, o) => [k, 0, 0, 0, o, 0, k, 0, 0, o, 0, 0, k, 0, o, 0, 0, 0, 1, 0];
        if (hueRotation) {
            const a = hueRotation * Math.PI / 180, c = Math.cos(a), s = Math.sin(a), l = [0.213, 0.715, 0.072], q = [[-0.213, -0.715, 0.928], [0.143, 0.14, -0.283], [-0.787, 0.715, 0.072]], o = [];
            for (let r = 0; r < 3; r++) o.push(...l.map((v, i) => v + c * ((r === i ? 1 : 0) - v) + s * q[r][i]), 0, 0);
            then(o.concat([0, 0, 0, 1, 0]));
        }
        if (saturation !== 1) then(mono(saturation));
        if (grayscale) then(mono(1 - grayscale));
        if (contrast !== 1) then(flat(contrast, 0.5 - contrast / 2));
        if (brightness) then(flat(1, brightness));
        if (invert) then(flat(1 - 2 * invert, invert));
        if (!Qt.colorEqual(multiply, "white")) then([multiply.r, 0, 0, 0, 0, 0, multiply.g, 0, 0, 0, 0, 0, multiply.b, 0, 0, 0, 0, 0, multiply.a, 0]);
        if (colorMatrix) then(Array.from(colorMatrix));
        return m;
    }
    readonly property bool identity: product.every((v, i) => Math.abs(v - (i % 6 === 0 ? 1 : 0)) < 1e-6)
    implicitWidth: holder.childrenRect.width
    implicitHeight: holder.childrenRect.height

    Item { id: holder; anchors.fill: parent }
    ShaderEffect {
        anchors.fill: parent
        visible: root.active
        readonly property var source: ShaderEffectSource { sourceItem: holder; hideSource: root.active }
        readonly property real toAlpha: root.luminanceToAlpha ? 1 : 0
        readonly property matrix4x4 matrix: { const p = root.product; return Qt.matrix4x4(p[0], p[1], p[2], p[3], p[5], p[6], p[7], p[8], p[10], p[11], p[12], p[13], p[15], p[16], p[17], p[18]); }
        readonly property vector4d offset: Qt.vector4d(root.product[4], root.product[9], root.product[14], root.product[19])
        fragmentShader: Qt.resolvedUrl("../shaders/colorMatrix.frag.qsb")
        layer.enabled: root.blur > 0
        layer.effect: MultiEffect { blurEnabled: true; blurMax: 64; blur: Math.min(1, root.blur / 32) }
    }
}
