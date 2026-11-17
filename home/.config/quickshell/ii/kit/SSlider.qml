import QtQuick

/**
 * Slider(value:in:step:) { label } minimumValueLabel: … maximumValueLabel: …
 * `design: "glass"` with a `backdrop`: the thumb is a drop, the fill is the pool it draws after itself.
 * `valueText`: a tag with the value goes along with the thumb while the user moves it.
 * `edited(value)` on every change by the user, `editing` is true while it is held (onEditingChanged).
 */
SControl {
    id: root
    property real value: 0
    property real from: 0
    property real to: 1
    property real step: 0 // 0: continuous
    property bool showsTicks: step > 0
    property var ticks: [] // Own marks: [{ value, label }] or numbers. Empty: one for each step
    property var neutralValue: null // The fill starts here
    property bool thumbVisible: true // .sliderThumbVisibility(.hidden)
    property bool vertical: false
    property string text
    property bool labelsHidden: false
    property var valueText: "" // A string or a function of the value: v => `${Math.round(v * 100)}%`
    readonly property bool saying: told.saying && told.text !== "" // SHelpTag keeps quiet meanwhile
    property string minimumLabel
    property string maximumLabel
    property string minimumIcon
    property string maximumIcon
    property color surface: Theme.groupedBg // Behind the track, seen through the lens
    property string design: "plain" // or "glass", for a slider over a picture
    property Item backdrop: null // What the glass bends. Must not contain the slider
    readonly property bool roomy: design === "glass"
    readonly property bool flowing: Theme.liquidGlass // The fill is a liquid: a pool, a neck, a drop under the thumb
    readonly property bool glassy: roomy && backdrop !== null && flowing
    readonly property alias thumb: lens
    property real thickness: 0 // Of a tall bar, as the volume of Control Center: the thumb lies in it. 0: a thin track
    readonly property bool tall: thickness > 0
    readonly property color trackColor: Theme.mix(surface, Qt.alpha(Theme.track, 1), Theme.track.a) // Opaque: hides the middle of the ticks
    readonly property alias liquidTrack: liquidTrack.item // On a plain track only while the thumb is held or flies
    property bool steered: false // Something else moves it now, as the volume keys: the lens stays open between the steps
    readonly property bool carried: steered && !Theme.reduceMotion
    onCarriedChanged: if (carried) pour(); else Qt.callLater(dry)
    property bool wet: false
    function pour(): void { if (flowing && visible) wet = true; }
    function dry(): void { if (!grip.pressed && !carried && !swing.running && !lens.lifted && !liquidTrack.item?.active) wet = false; }
    readonly property bool editing: grip.pressed
    signal edited(real value)

    // Read by Accessible
    readonly property real minimumValue: from
    readonly property real maximumValue: to
    readonly property real stepSize: jump
    readonly property real span: Math.max(1e-9, to - from)
    readonly property real jump: step > 0 ? step : span / 20
    readonly property real fraction: Math.max(0, Math.min(1, (value - from) / span))
    readonly property real thumbHeight: tall ? thickness * 24 / 28 : (roomy ? { mini: 14, small: 18, regular: 24, large: 30, extraLarge: 38 } : { mini: 12, small: 14, regular: 16, large: 20, extraLarge: 24 })[controlSize] ?? 16
    readonly property real trackWidth: tall ? thickness : roomy ? Math.round(thumbHeight * 0.54) : ({ mini: 4, small: 5, regular: 6, large: 7, extraLarge: 8 })[controlSize] ?? 6
    readonly property var marks: {
        if (ticks.length) return ticks.map(t => typeof t === "number" ? { value: t, label: "" } : t);
        if (!showsTicks || step <= 0 || span / step > 50) return []; // More than that is noise
        return Array.from({ length: Math.floor(span / step + 1e-6) + 1 }, (_, i) => ({ value: from + i * step, label: "" }));
    }
    readonly property bool hasTickLabels: marks.some(t => t.label)
    readonly property bool titled: !labelsHidden && text !== ""

    function clean(v: real): real {
        let r = Math.max(from, Math.min(to, v));
        if (step > 0) r = Math.min(to, from + Math.round((r - from) / step) * step);
        return Number(r.toPrecision(12)); // Without the tail of 0.1 + 0.2
    }
    function set(v: real): void {
        const next = clean(v);
        if (next === value) return;
        Theme.write(root, "value", next); // The binding of the page stays
        edited(next);
    }
    function nudge(steps: real): void {
        byKeyboard = true;
        swing.fly();
        linger.restart();
        set(value + steps * jump);
    }
    label: text
    role: Accessible.Slider
    cursorShape: Qt.ArrowCursor // Over the labels. The track has its own
    Accessible.onIncreaseAction: set(value + jump)
    Accessible.onDecreaseAction: set(value - jump)
    implicitWidth: vertical ? Math.max(rail.breadth, low.width, high.width) : 220 + (titled ? title.implicitWidth + 10 : 0)
    implicitHeight: vertical ? 160 : Math.max(rail.breadth, low.height, high.height, titled ? title.implicitHeight : 0)
    Keys.onRightPressed: nudge(1)
    Keys.onLeftPressed: nudge(-1)
    Keys.onUpPressed: nudge(1)
    Keys.onDownPressed: nudge(-1)
    Keys.onPressed: event => {
        const page = Math.max(1, Math.round(span / jump / 10));
        if (event.key === Qt.Key_Home) nudge(-1e9);
        else if (event.key === Qt.Key_End) nudge(1e9);
        else if (event.key === Qt.Key_PageUp) nudge(page);
        else if (event.key === Qt.Key_PageDown) nudge(-page);
        else return;
        event.accepted = true;
    }

    component End: Row {
        property string text
        property string icon
        spacing: 0
        SIcon { visible: parent.icon !== ""; name: parent.icon; size: root.m.icon; color: Theme.label2; filled: true }
        SText { visible: parent.text !== ""; text: parent.text; font.pixelSize: root.m.font - 1; level: "secondary"; font.features: ({ tnum: 1 }) }
    }
    SText { id: title; visible: root.titled && !root.vertical; text: root.text; font.pixelSize: root.m.font; y: rail.middle - height / 2 }
    End {
        id: low
        readonly property bool shown: root.minimumLabel !== "" || root.minimumIcon !== ""
        text: root.minimumLabel; icon: root.minimumIcon
        x: root.vertical ? (root.width - width) / 2 : title.visible ? title.width + 10 : 0
        y: root.vertical ? root.height - height : rail.middle - height / 2
    }
    End {
        id: high
        readonly property bool shown: root.maximumLabel !== "" || root.maximumIcon !== ""
        text: root.maximumLabel; icon: root.maximumIcon
        x: root.vertical ? (root.width - width) / 2 : root.width - width
        y: root.vertical ? 0 : rail.middle - height / 2
    }

    Item { // Always horizontal inside: a vertical slider is turned
        id: rail
        readonly property real start: root.vertical ? (low.shown ? low.height + 6 : 0) : low.x + (low.shown ? low.width + 8 : 0)
        readonly property real end: high.shown ? (root.vertical ? high.height + 6 : high.width + 8) : 0
        readonly property real middle: root.hasTickLabels ? root.thumbHeight / 2 + 4 : root.height / 2
        readonly property real breadth: Math.max(root.thumbHeight + 6, root.m.height - 6) + (root.hasTickLabels ? 16 : 0)
        width: Math.max(40, (root.vertical ? root.height : root.width) - start - end)
        height: root.thumbHeight + 8
        x: root.vertical ? (root.width - width) / 2 : start
        y: root.vertical ? end + (width - height) / 2 : middle - height / 2
        rotation: root.vertical ? -90 : 0

        readonly property real travel: width - thumb.width - pad * 2
        readonly property real shownX: swing.position // Left edge of the thumb
        readonly property real shownFraction: travel > 0 ? Math.max(0, Math.min(1, (shownX - pad) / travel)) : 0
        function at(fraction: real): real { return pad + thumb.width / 2 + fraction * travel; }
        readonly property real pad: root.tall ? root.thickness / 14 : 0
        readonly property real neutralX: root.neutralValue === null ? 0 : at((root.neutralValue - root.from) / root.span)
        readonly property real valueX: at(shownFraction)

        Repeater {
            model: root.marks
            Item {
                id: tick
                required property var modelData
                readonly property real place: rail.at((modelData.value - root.from) / root.span)
                // The drop parts them: they step aside and close again behind it
                readonly property real off: root.glassy && root.thumbVisible ? place - swing.position - thumb.width / 2 : 1e4
                x: place + Math.tanh(off / 6) * thumb.width * 0.42 * Math.exp(-off * off / (thumb.width * thumb.width))
                y: rail.height / 2
                Rectangle {
                    x: -width / 2
                    y: -height / 2
                    width: Theme.increaseContrast ? 2 : 1.5
                    height: root.trackWidth + 8
                    radius: width / 2
                    color: Theme.label3
                }
                SText {
                    visible: tick.modelData.label !== ""
                    text: tick.modelData.label
                    style: "caption"
                    level: "secondary"
                    rotation: root.vertical ? 90 : 0
                    x: Math.max(0, Math.min(rail.width - width, tick.place - width / 2)) - tick.x // Under its value also when the mark steps aside
                    y: root.thumbHeight / 2 + 5
                }
            }
        }
        Rectangle {
            id: track
            visible: !liquidTrack.item
            y: (parent.height - height) / 2
            width: parent.width
            height: root.trackWidth
            radius: height / 2
            color: root.trackColor
            border.width: Theme.increaseContrast ? 1 : 0
            border.color: Theme.controlBorder
            Rectangle {
                readonly property bool centered: root.neutralValue !== null
                x: centered ? Math.min(rail.neutralX, rail.valueX) : 0
                width: centered ? Math.abs(rail.valueX - rail.neutralX) : root.thumbVisible ? rail.valueX : rail.shownFraction * parent.width
                height: parent.height
                radius: height / 2
                color: thumb.fill
            }
        }
        SKnobMotion { // Exact under the finger, goes on with the speed of the release
            id: swing
            length: thumb.width
            travel: rail.travel
            visible: root.visible && (root.Window.window?.visible ?? false)
            opens: root.thumbVisible
            target: rail.pad + root.fraction * rail.travel
            grabbed: grip.moved && root.step <= 0
            held: grip.pressed
            pull: root.thumbVisible ? 0 : rubber(grip.beyond) // SLiquidKnob does it by itself
            onFlyingChanged: if (flying) root.pour()
            onRunningChanged: if (!running) Qt.callLater(root.dry)
        }
        Item {
            id: thumb
            readonly property color fill: Theme.windowActive ? root.tint : Theme.selection
            readonly property bool below: root.neutralValue !== null && rail.valueX < rail.neutralX // The filled side is on the right
            readonly property bool even: root.neutralValue !== null && Math.abs(rail.valueX - rail.neutralX) < 0.5
            width: height * lens.aspect
            height: root.thumbHeight
            x: swing.position
            y: (parent.height - height) / 2
            Rectangle { // Shape for the focus ring. Would show inside the lens
                anchors.fill: parent
                radius: height / 2
                color: "transparent"
                SFocusRing { shown: root.focusVisible && root.thumbVisible && !lens.lifted; targetRadius: parent.radius }
            }
        }
        Rectangle { // Without a thumb the track shows the focus
            anchors.fill: track
            visible: !root.thumbVisible
            color: "transparent"
            radius: track.radius
            SFocusRing { shown: root.focusVisible && !root.thumbVisible }
        }
        MouseArea {
            id: grip
            property real offset // Where the thumb was taken, from its center
            property real beyond: 0
            property bool moved: false
            property real startX
            anchors.fill: parent
            preventStealing: true
            cursorShape: moved ? Qt.ClosedHandCursor : Qt.PointingHandCursor
            onPressedChanged: if (pressed) root.pour(); else Qt.callLater(root.dry)
            onPressed: event => {
                root.takeFocus();
                const center = rail.valueX;
                startX = event.x;
                offset = Math.abs(event.x - center) <= thumb.width / 2 + 2 && root.thumbVisible ? event.x - center : 0;
                if (!offset) follow(event.x); // The thumb comes to the pointer
            }
            onPositionChanged: event => {
                if (!moved && Math.abs(event.x - startX) < 2) return;
                moved = true;
                follow(event.x);
            }
            onReleased: rest()
            onCanceled: rest()
            function rest(): void { moved = false; beyond = 0; }
            function follow(x: real): void {
                const wanted = x - offset - thumb.width / 2 - rail.pad, held = Math.max(0, Math.min(rail.travel, wanted));
                beyond = wanted - held;
                if (rail.travel > 0) root.set(root.from + held / rail.travel * root.span);
            }
        }
    }
    Loader { // Outside of the turned rail: the picture behind the glass must not turn
        id: liquidTrack
        active: root.flowing && (root.glassy || root.wet)
        width: root.vertical ? root.trackWidth : rail.width
        height: root.vertical ? rail.width : root.trackWidth
        x: root.vertical ? (root.width - width) / 2 : rail.x
        y: root.vertical ? rail.y + (rail.height - rail.width) / 2 : rail.y + (rail.height - height) / 2
        sourceComponent: SLiquidTrack {
            covered: lens.lifted
            kind: root.thumbVisible ? "slider" : "progress"
            backdrop: root.glassy ? root.backdrop : null
            inset: root.glassy ? 1.5 : 0
            ground: root.trackColor
            upright: root.vertical
            leadX: root.tall ? half * 0.62 : root.thumbHeight * 0.3
            leadY: leadX
            neutral: root.neutralValue === null ? inset : rail.neutralX
            fraction: root.fraction
            held: lens.held
            target: root.thumbVisible ? swing.position + thumb.width / 2 : root.fraction * length
            paints: [thumb.fill]
            onActiveChanged: if (!active) Qt.callLater(root.dry)
        }
    }
    SLiquidKnob { // Outside of the turned rail too: its light comes from above
        id: lens
        visible: root.thumbVisible
        upright: root.vertical
        width: root.vertical ? root.thumbHeight : thumb.width
        height: root.vertical ? thumb.width : root.thumbHeight
        x: root.vertical ? (root.width - width) / 2 : rail.x + place
        y: root.vertical ? liquidTrack.y + rail.width - place - height : rail.y + (rail.height - height) / 2
        place: swing.position
        targetX: swing.position
        held: root.enabled && root.thumbVisible && (grip.pressed || root.carried || swing.flying)
        pull: rubber(grip.beyond)
        onLiftedChanged: if (!lifted) Qt.callLater(root.dry)
        trackHeight: root.trackWidth
        trackLength: rail.width
        pool: liquidTrack.item
        fillX: thumb.even ? -1e4 : 0
        fillColor: liquidTrack.item ? Qt.alpha(thumb.fill, root.glassy ? 0.82 : 1) : thumb.below ? track.color : thumb.fill
        trackColor: root.glassy ? (liquidTrack.item?.glassColor ?? Theme.track) : liquidTrack.item ? root.trackColor : thumb.below ? thumb.fill : track.color
        Rectangle { // A white knob on a light surface needs an edge
            anchors.fill: parent
            visible: Theme.increaseContrast
            radius: Math.min(width, height) / 2
            color: "transparent"
            border.width: 1
            border.color: Theme.controlBorder
        }
    }
    Timer { id: linger; interval: 700 } // A step is too short to read the value
    SValueTag {
        id: told
        knob: lens
        upright: root.vertical
        reach: (lens.thickness + lens.lensItem.high) / 2
        saying: root.enabled && root.visible && (grip.pressed || linger.running || swing.own && swing.flying)
        text: typeof root.valueText === "function" ? root.valueText(root.value) : root.valueText
    }
    WheelHandler { // Only a focused slider takes the vertical wheel, so the page scrolls past it
        property real rest: 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        enabled: root.enabled && root.activeFocus
        onWheel: event => {
            rest += (event.angleDelta.y || -event.angleDelta.x) / 120;
            const whole = root.step > 0 ? Math.trunc(rest) : rest;
            if (!whole) return;
            rest -= whole;
            const keyboard = root.byKeyboard;
            root.nudge(whole);
            root.byKeyboard = keyboard;
        }
    }
}
