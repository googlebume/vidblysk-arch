import QtQuick
import QtQuick.Effects

/**
 * .glassEffect(.regular / .clear, in: shape). For the layer of controls only: bars, menus, popovers, floating buttons.
 * `backdrop` is the item seen through the glass. It must not contain this glass. null: a plain fill, as opaque as Theme.glassFill.
 * The glass bends the picture at its thick rim, its light runs after the pointer, and it darkens or lightens
 * what is behind only as much as Theme.label needs to be read on it.
 * Buttons that share it set `hull: thisGlass`: a pulled button takes the outline along, see SHull.qml.
 */
Item {
    id: root
    property Item backdrop: null
    property real radius: Theme.radius.popup
    property string variant: "regular" // regular, clear, identity
    property color tint: "transparent"
    property bool shadow: true
    property bool live: true
    property real blurRadius: variant === "clear" ? 6 : 28
    property point tilt // How a press leans it, -1…1. Set by SLiquid
    readonly property bool solid: Theme.reduceTransparency || Theme.increaseContrast
    readonly property bool real: backdrop !== null && !solid && variant !== "identity" && width > 1 && height > 1 && visible
    // Large glass has more body, or a page under a menu would be too busy
    readonly property real body: variant === "clear" ? 0 : Math.max(0.06, Math.min(1, (Math.min(width, height) - 60) / 140) * (Theme.dark ? 0.5 : 0.6))
    // Read by the shader here and by the neck to a neighbour in SLiquidBridge
    readonly property color paint: tint.a > 0 ? Qt.alpha(tint, tint.a * (variant === "clear" ? 0.62 : 0.86)) : "transparent"
    readonly property color veil: Qt.alpha(Theme.raisedBg, body)
    readonly property real bend: Theme.reduceMotion || !Theme.liquid ? 0 : (variant === "clear" ? 34 : 26) * Theme.glassBend
    readonly property real rim: Math.min(1.5, (Theme.dark ? 0.62 : 0.9) * Theme.glassRim)
    readonly property real night: variant === "clear" || Theme.dark ? 1 : 0
    readonly property real cap: variant === "clear" ? 0.4 : 0.14
    property bool opaque: false // Solid on purpose: Theme.glassFill does not count
    readonly property bool hollow: backdrop === null && !opaque && Theme.glassHollow // Translucent to what is behind the window
    readonly property color base: {
        if (hollow) return tint.a > 0 ? Qt.alpha(tint, tint.a * Theme.glassFill) : Qt.alpha(Theme.raisedBg, Theme.glassFill);
        const under = Qt.alpha(Theme.raisedBg, variant === "clear" ? (Theme.dark ? 0.18 : 0.12) : (Theme.dark ? 0.62 : 0.6));
        return tint.a > 0 ? Theme.mix(under, Qt.alpha(tint, 0.8), 0.85) : under;
    }
    readonly property color color: base // Neighbours without glass flow into it, see SLiquidBridge

    property var pulls: [null, null]
    readonly property alias bulges: shape.bulges
    readonly property alias pulled: shape.pulled
    /** The same as writing `pulls`: slot 0 or 1, an empty box lets go */
    function pull(slot: int, box: rect, radius: real): void { const all = pulls.slice(); all[slot] = box.width > 0 ? { box: box, radius: radius } : null; pulls = all; }
    /** Distance from a point to the outline, < 0 inside */
    function outlineAt(x: real, y: real): real { return shape.outlineAt(x, y); }
    SHullShape { id: shape; pulls: root.pulls; radius: root.radius }

    Repeater { // The pulled part has its own shadow, deeper the further it is out
        model: 2
        SShadow {
            required property int index
            readonly property var bulge: shape.bulges[index]
            visible: bulge !== null && root.shadow && !root.hollow && root.variant !== "identity"
            x: bulge?.box.x ?? 0; y: bulge?.box.y ?? 0; width: bulge?.box.width ?? 0; height: bulge?.box.height ?? 0
            radius: bulge?.radius ?? 0
            blur: 28; offset.y: 8; color: Theme.shadow
            opacity: 0.4 * Math.min(1, (bulge?.out ?? 0) / 10)
        }
    }
    SShadow {
        anchors.fill: parent
        visible: root.shadow && !root.hollow && root.variant !== "identity"
        radius: root.radius
        blur: 28
        offset.y: 8
        color: Theme.shadow
        opacity: 0.7
    }
    Loader {
        anchors.fill: parent
        active: root.hollow && root.shadow && root.variant !== "identity"
        sourceComponent: Item { SGlassShade { radius: root.radius; hull: shape; opacity: 0.7 } }
    }
    Loader { // Most buttons have no glass: they do not pay for it
        anchors.fill: parent
        active: root.backdrop !== null
        sourceComponent: Item {
            SGlassBackdrop { id: blurred; anchors.fill: parent; anchors.margins: -shape.pad; wanted: root.real; backdrop: root.backdrop; live: root.live; blurRadius: root.blurRadius * Theme.glassBlur * (Math.min(root.width, root.height) > 100 && root.variant !== "clear" ? 1.2 : 0.75) }
            SGlassLight { id: light; anchors.fill: parent; visible: root.real }
            ShaderEffect {
                anchors.fill: parent
                anchors.margins: -pad
                visible: root.real
                readonly property real pad: shape.pad
                readonly property vector4d bulgeA: shape.bulgeA
                readonly property vector4d bulgeB: shape.bulgeB
                readonly property vector4d bulgeInfo: shape.bulgeInfo
                readonly property var under: blurred
                readonly property var sharp: blurred.sharp
                readonly property real radius: root.radius
                readonly property real bend: root.bend
                readonly property real rim: root.rim
                readonly property real dark: root.night
                readonly property real cap: root.cap
                readonly property real crisp: root.variant === "clear" ? 1 : 0.75
                readonly property real glow: light.glow
                readonly property point point: light.point
                readonly property point tilt: root.tilt
                readonly property size size: Qt.size(width, height)
                readonly property color tint: root.paint
                readonly property color veil: root.veil
                property real joints: 0 // Set by SLiquidBridge while a pressed neighbour flows into this one
                property matrix4x4 boxesA
                property matrix4x4 boxesB
                property matrix4x4 boxesC
                property matrix4x4 infosA
                property matrix4x4 infosB
                property matrix4x4 infosC
                property matrix4x4 colorsA
                property matrix4x4 colorsB
                property matrix4x4 colorsC
                fragmentShader: Qt.resolvedUrl("../shaders/glassPlate.frag.qsb")
            }
        }
    }
    Loader {
        anchors.fill: parent
        active: !root.real && root.variant !== "identity"
        sourceComponent: SHull {
            radius: root.radius
            color: root.hollow ? root.base : root.tint.a > 0 ? root.tint : root.solid || root.opaque ? Theme.raisedBg : Qt.alpha(Theme.raisedBg, Theme.glassFill)
            borderWidth: 1
            borderColor: root.solid && Theme.increaseContrast ? Theme.controlBorder : Theme.separator
            pulls: root.pulls
        }
    }
}
