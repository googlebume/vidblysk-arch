import QtQuick
import QtQuick.Shapes
import "SAnimMath.js" as Anim

/**
 * A symbol with .symbolEffect(…). `play()` or a change of `trigger` runs it once, `isActive` keeps it going.
 * effect: bounce, wiggle, rotate, pulse, breathe, variableColor, scale, appear, disappear, drawOn, drawOff.
 * A new `name` is .contentTransition(.symbolEffect(.replace)). Hits add up: a second bounce in flight takes over the speed.
 */
Item {
    id: root
    property string name
    property real size: 28
    property bool filled: false
    property int weight: 400
    property color color: Theme.label
    property int style: Text.Normal // As in Text: Text.Outline, Raised, Sunken, for a symbol over a picture
    property color styleColor: Theme.shadow
    property string effect: "bounce"
    property var trigger: undefined
    property bool isActive: false
    property real speed: 1 // SymbolEffectOptions
    property int repeatCount: 1
    property string direction: "up" // bounce and scale: up, down. rotate: clockwise, counterClockwise
    property string replaceStyle: "downUp" // downUp, upUp, offUp
    property var layers: [] // variableColor: names of the parts from the inner one, such as wifi_1_bar, wifi_2_bar, wifi
    property bool cumulative: true // variableColor: .cumulative or .iterative
    property string drawPath: "" // drawOn: an SVG path in a square of 24. The font has outlines only, no strokes to draw along
    implicitWidth: size * 1.2
    implicitHeight: size * 1.2
    readonly property bool looping: clock.running
    readonly property bool still: Theme.reduceMotion
    readonly property bool draws: effect === "drawOn" || effect === "drawOff"

    // --- Hits: bounce, wiggle, rotate
    SSpringValue { id: grow; target: 1; response: 0.38 / root.speed; dampingFraction: 0.42; epsilon: 0.001 }
    SSpringValue { id: tilt; response: 0.26 / root.speed; dampingFraction: 0.2; epsilon: 0.1 }
    SSpringValue { id: spin; response: 0.9 / root.speed; dampingFraction: 0.8; epsilon: 0.1 }
    SAnimatedValue { id: dip; animation: Anim.easeOut(0.25) } // With less motion a hit is a short dim
    property int hitsLeft: 0
    function hit(): void {
        if (still) { dip.set(1); dip.target = 0; return; }
        if (effect === "bounce") grow.animateTo(1, (direction === "down" ? -5 : 5) * speed);
        else if (effect === "wiggle") tilt.animateTo(0, 420 * speed);
        else if (effect === "rotate") spin.target += direction === "counterClockwise" ? -360 : 360;
    }
    Timer { id: again; interval: (root.effect === "rotate" ? 1000 : 750) * Theme.slow / root.speed; repeat: true
        running: !root.still && root.visible && (root.hitsLeft > 0 || (root.isActive && (root.effect === "bounce" || root.effect === "wiggle")))
        onTriggered: { if (root.hitsLeft > 0) root.hitsLeft--; root.hit(); } }

    // --- Loops: pulse, breathe, variableColor, endless rotate. They end at the end of a turn
    property real turn: 0
    readonly property real period: ({ pulse: 1.6, breathe: 2.4, variableColor: 1.6, rotate: 1.6 })[effect] ?? 1
    readonly property bool loops: effect === "pulse" || effect === "breathe" || effect === "variableColor" || effect === "rotate"
    readonly property real wave: (1 - Math.cos(turn * 2 * Math.PI)) / 2 // 0 at the start and at the end
    property int turnsLeft: 0
    FrameAnimation {
        id: clock
        running: root.visible && !root.still && root.loops && (root.isActive || root.turn > 0 || root.turnsLeft > 0)
        onTriggered: {
            const next = root.turn + Math.min(0.1, frameTime) * root.speed / root.period / Theme.slow;
            if (next < 1) { root.turn = next; return; }
            if (root.turnsLeft > 0) root.turnsLeft--;
            root.turn = root.isActive || root.turnsLeft > 0 ? next - 1 : 0;
        }
    }
    onStillChanged: turn = 0

    // --- States: scale, appear, disappear, draw
    SAnimatedValue { id: zoom; target: root.effect === "scale" && root.isActive ? (root.direction === "down" ? 0.8 : 1.25) : 1; animation: Anim.bouncy(0.4) }
    readonly property bool hiddenNow: effect === "disappear" ? isActive : effect === "appear" || effect === "drawOn" ? !isActive : effect === "drawOff" && isActive
    SAnimatedValue { id: presence; target: root.hiddenNow ? 0 : 1; animation: root.draws ? Anim.easeInOut(0.7 / root.speed) : Anim.snappy(0.4) }

    function play(): void {
        if (loops && effect !== "rotate") { if (still) hit(); else turnsLeft = Math.max(1, repeatCount); return; }
        if (hiddenNow || effect === "appear" || effect === "disappear" || draws) {
            const to = presence.target;
            presence.set(to > 0.5 ? 0 : 1);
            presence.target = Qt.binding(() => root.hiddenNow ? 0 : 1);
            return;
        }
        hitsLeft = repeatCount - 1;
        hit();
    }
    property bool ready: false
    onTriggerChanged: if (ready) play()

    // --- Replace
    SAnimatedValue { id: swap; animation: root.still ? Anim.easeOut(0.15) : Anim.snappy(0.4) }
    property string previous
    property string current
    property real leftover: 0
    onNameChanged: {
        if (!ready) return;
        leftover = Math.min(1, swap.value);
        previous = current;
        current = name;
        swap.set(0);
        swap.target = 1;
    }
    Component.onCompleted: { current = name; swap.set(1); ready = true; }

    Item {
        id: body
        anchors.fill: parent
        scale: Math.max(0.01, grow.value * zoom.value * (root.effect === "breathe" ? 1 + 0.14 * root.wave : 1) * (root.draws || root.still ? 1 : 0.5 + 0.5 * presence.value))
        rotation: tilt.value + spin.value + (root.effect === "rotate" && !root.still ? (root.direction === "counterClockwise" ? -360 : 360) * root.turn : 0)
        opacity: Math.max(0, Math.min(1, (root.draws && !root.still ? 1 : presence.value) * (1 - 0.6 * dip.value)
            * (root.effect === "pulse" ? 1 - 0.65 * root.wave : root.effect === "breathe" ? 1 - 0.3 * root.wave : 1)))

        SIcon { // Leaves
            anchors.centerIn: parent
            name: root.previous; size: root.size; filled: root.filled; weight: root.weight; color: root.color; style: root.style; styleColor: root.styleColor; renderType: Text.CurveRendering // It grows
            readonly property real gone: Math.max(0, Math.min(1, swap.value * 2))
            visible: opacity > 0
            opacity: root.leftover * (1 - gone)
            scale: root.still || root.replaceStyle === "offUp" ? 1 : root.replaceStyle === "upUp" ? 1 + 0.4 * gone : 1 - 0.5 * gone
        }
        SIcon { // Comes
            id: icon
            anchors.centerIn: parent
            visible: !(root.draws && root.drawPath !== "") && root.layers.length === 0
            name: root.current; size: root.size; filled: root.filled; weight: root.weight; color: root.color; style: root.style; styleColor: root.styleColor; renderType: Text.CurveRendering // It grows
            readonly property real here: Math.max(0, swap.value * 1.6 - 0.6)
            opacity: Math.min(1, here)
            scale: root.still ? 1 : 0.5 + 0.5 * here
            layer.enabled: root.draws && root.drawPath === "" && presence.value < 1 && !root.still
            layer.effect: ShaderEffectSource { sourceRect: Qt.rect(0, 0, icon.width * presence.value, icon.height); width: icon.width * presence.value }
        }
        Repeater { // variableColor: parts from the inner one, the outer ones cover more
            model: root.layers
            SIcon {
                required property string modelData
                required property int index
                readonly property real at: root.turn * (root.layers.length + 1) - index
                readonly property bool playing: root.effect === "variableColor" && clock.running
                anchors.centerIn: parent
                z: -index
                name: modelData; size: root.size; filled: root.filled; weight: root.weight; color: root.color; style: root.style; styleColor: root.styleColor; renderType: Text.CurveRendering
                opacity: !playing ? (index === root.layers.length - 1 ? 1 : 0) : 0.28 + 0.72 * Math.max(0, Math.min(1, root.cumulative ? at * 2 : (1 - Math.abs(at - 0.5)) * 1.6))
            }
        }
        Shape { // drawOn along the strokes
            visible: root.draws && root.drawPath !== ""
            anchors.centerIn: parent
            width: 24; height: 24
            scale: root.size / 24
            preferredRendererType: Shape.CurveRenderer
            opacity: root.still ? presence.value : presence.value > 0.002 ? 1 : 0
            ShapePath {
                strokeColor: root.color; strokeWidth: 2; fillColor: "transparent"
                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                trim.end: root.still ? 1 : Math.max(0, Math.min(1, presence.value))
                PathSvg { path: root.drawPath }
            }
        }
    }
}
