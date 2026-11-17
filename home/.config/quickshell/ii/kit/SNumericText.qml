import QtQuick
import QtQuick.Effects
import "SAnimMath.js" as Anim

/**
 * .contentTransition(.numericText(value:)): only the digits that changed roll, up when the number grows, down when it falls.
 * Set `text`; the direction comes from `value`, or from `countsDown`.
 */
Item {
    id: root
    property string text
    property real value: NaN
    property bool countsDown: false
    property string style: "largeTitle"
    property bool emphasized: true
    property color color: Theme.label
    property string decimalSeparator: ","
    property var animation: Anim.snappy(0.45)
    implicitWidth: total.value
    implicitHeight: sample.implicitHeight
    Accessible.role: Accessible.StaticText
    Accessible.name: text

    readonly property SSpringValue total: SSpringValue { response: 0.4 }
    property var glyphs: ({}) // Place from the decimal point -> glyph
    property real lastValue: NaN
    readonly property bool down: isNaN(value) || isNaN(lastValue) ? countsDown : value < lastValue
    property bool ready: false

    SText { id: sample; visible: false; text: "0"; style: root.style; emphasized: root.emphasized; font.features: ({ tnum: 1 }) }
    FontMetrics { id: metrics; font: sample.font }

    function update(animated: bool): void {
        const point = text.lastIndexOf(decimalSeparator), base = point < 0 ? text.length : point;
        const next = {};
        const sign = down ? -1 : 1;
        let x = 0, turn = 0;
        for (let i = 0; i < text.length; i++) {
            const key = i - base, ch = text[i], old = glyphs[key];
            if (old && old.glyph === ch) { old.at.target = x; next[key] = old; }
            else {
                const wait = animated ? 0.028 * turn++ : 0;
                if (old) old.leave(sign, wait);
                const fresh = glyph.createObject(root, { glyph: ch });
                fresh.at.jump(old ? old.at.value : x);
                fresh.at.target = x;
                if (animated) fresh.enter(sign, wait); else fresh.roll.set(0);
                next[key] = fresh;
            }
            x += metrics.advanceWidth(ch);
        }
        for (const key in glyphs) if (!next[key]) glyphs[key].leave(sign, 0);
        glyphs = next;
        if (animated) total.target = x; else total.jump(x);
        lastValue = value;
    }
    function rebuild(): void { // Another font: no motion
        for (const key in glyphs) glyphs[key].destroy();
        glyphs = {};
        update(false);
    }
    onTextChanged: if (ready) Qt.callLater(update, true) // After `value`, whichever comes first
    onStyleChanged: if (ready) Qt.callLater(rebuild)
    Connections { target: Theme; function onTextScaleChanged() { Qt.callLater(root.rebuild); } }
    Component.onCompleted: { update(false); ready = true; }

    Component {
        id: glyph
        SText {
            id: digit
            property string glyph
            property bool gone: false
            readonly property SAnimatedValue roll: SAnimatedValue { onCompleted: if (digit.gone) digit.destroy() } // -1 above, 0 here, 1 below
            readonly property SSpringValue at: SSpringValue { response: 0.4 }
            readonly property real away: Math.min(1, Math.abs(roll.value))
            function enter(sign: int, wait: real): void { roll.set(sign); roll.animation = root.animation.delay(wait); roll.target = 0; }
            function leave(sign: int, wait: real): void { gone = true; roll.animation = root.animation.delay(wait); roll.target = -sign; }
            text: glyph
            style: root.style
            emphasized: root.emphasized
            color: root.color
            font.features: ({ tnum: 1 })
            x: at.value
            y: Theme.reduceMotion ? 0 : roll.value * height * 0.62
            scale: Theme.reduceMotion ? 1 : 1 - 0.35 * away
            opacity: 1 - away
            layer.enabled: away > 0.02 && !Theme.reduceMotion
            layer.effect: MultiEffect { blurEnabled: true; blurMax: 12; blur: digit.away }
            Accessible.ignored: true
        }
    }
}
