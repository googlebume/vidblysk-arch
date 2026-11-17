import QtQuick
import "SAnimMath.js" as Anim

/**
 * .contentTransition(…) for a text whose content changes in place: opacity, interpolate, identity.
 * interpolate: size, weight and color flow from one to the other. For digits use SNumericText, for symbols SSymbolEffect.
 */
Item {
    id: root
    property string text
    property string transition: "opacity"
    property var animation: Anim.smooth(0.35)
    property string style: "body"
    property real fontSize: Theme.textSize(style)
    property int fontWeight: Theme.textStyles[style]?.[2] ?? 400
    property color color: Theme.label
    readonly property bool flows: transition === "interpolate" && !Theme.reduceMotion
    readonly property bool fades: transition === "opacity" || (transition === "interpolate" && Theme.reduceMotion)
    implicitWidth: Math.max(front.implicitWidth, back.opacity > 0 ? back.implicitWidth : 0)
    implicitHeight: front.implicitHeight
    Accessible.role: Accessible.StaticText
    Accessible.name: text

    readonly property SAnimatedValue size: SAnimatedValue { target: root.fontSize; animation: root.flows ? root.animation : null }
    readonly property SAnimatedValue weight: SAnimatedValue { target: root.fontWeight; animation: root.flows ? root.animation : null }
    readonly property SAnimatedValue fade: SAnimatedValue { animation: root.fades ? root.animation : null }
    property real leftover: 0
    property bool ready: false
    Component.onCompleted: { front.text = text; fade.set(1); ready = true; }
    onTextChanged: {
        if (!ready) return;
        leftover = fade.value;
        back.text = front.text;
        front.text = text;
        if (!fades) { fade.set(1); return; } // interpolate flows by itself, identity just changes
        fade.set(0);
        fade.target = 1;
    }
    SText {
        id: back
        style: root.style
        anchors.verticalCenter: parent.verticalCenter
        color: root.color
        font.pixelSize: Math.max(1, root.size.value)
        weight: Math.max(1, Math.round(root.weight.value))
        opacity: root.leftover * (1 - Math.min(1, root.fade.value))
        visible: opacity > 0
    }
    SText {
        id: front
        style: root.style
        anchors.verticalCenter: parent.verticalCenter
        color: root.color
        font.pixelSize: Math.max(1, root.size.value) // Zero is not allowed, also before the first frame
        weight: Math.max(1, Math.round(root.weight.value))
        opacity: Math.max(0, Math.min(1, root.fade.value))
        Behavior on color { enabled: root.transition !== "identity"; SFade {} }
        renderType: root.flows ? Text.CurveRendering : Text.NativeRendering
    }
}
