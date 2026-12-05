pragma ComponentBehavior: Bound
import qs.kit
import QtQuick

/**
 * Several levels side by side or one under another, as many as there is room for.
 * `shape`: slider, thick, vertical, columns, or one of WidgetIndicator. What cannot be changed gets the indicator that looks like the slider.
 */
Item {
    id: root
    required property WidgetContent widget
    property var wanted: []
    readonly property var kinds: kept.laid
    readonly property int count: kept.model.count
    WidgetRows { id: kept; wanted: root.wanted; shown: root.shown; cells: () => `${root.grid.columns} ${root.grid.rows}` }
    property var sources: ({}) // By kind: { name, value, icon, tone, ready, lowIsBad, animates, set(value), press(), open(), menu }. Without `set` it is only shown. `press` is for its symbol, `open` shows more about it: a click beside the control. `menu`: kind of WidgetMenuContent for a right click on the symbol
    property string shape: "slider"
    property bool glass: false
    property string color: "accent" // accent, own, mono, ramp
    property bool percents: true
    property var extras: [] // Of the sliders: ticks, labels, steps, ends, middle, bare
    readonly property bool sliding: ["slider", "thick", "vertical", "columns"].includes(shape)
    readonly property bool tall: shape === "vertical" || shape === "columns" || shape === "column"
    readonly property bool round: ["ring", "arc"].includes(shape)
    readonly property real smallText: widget.smallText
    readonly property real least: Math.round(22 * Theme.textScale) // Of a standing one: the symbol just fits
    readonly property real gap: tall ? Math.max(4, Math.min(Math.round(10 * Theme.textScale), (width - kinds.length * 34 * Theme.textScale) / Math.max(1, kinds.length - 1))) : Math.round((round ? 10 : 8) * Theme.textScale)
    // The percentages under the marks need higher rows
    readonly property real labelled: sliding && !tall && extras.includes("labels") ? Math.round((shape === "thick" ? 54 : 46) * Theme.textScale) : 0
    readonly property bool labels: labelled > 0 && width >= 200 * Theme.textScale && kinds.length * (labelled + gap) - gap <= height
    function toneOf(kind: string): color {
        const source = sources[kind], v = Math.max(0, Math.min(1, source.lowIsBad ? 1 - source.value : source.value));
        return color === "mono" ? Theme.label : color === "own" ? source.tone : color === "ramp" ? (v <= 0.5 ? Theme.mix(Theme.green, Theme.yellow, v * 2) : Theme.mix(Theme.yellow, Theme.red, v * 2 - 1)) : Theme.accent;
    }

    readonly property var grid: {
        const count = Math.max(1, kinds.length);
        if (tall) { const most = Math.floor((width + gap + 0.5) / (least + gap)); return { columns: Math.max(1, Math.min(count, most)), rows: 1 }; }
        if (!round) return { columns: 1, rows: Math.min(count, Math.floor((height + gap) / (Math.round((root.shape === "thick" ? 36 : 28) * Theme.textScale) + gap))) };
        let best = { columns: 1, rows: 1, side: 0 };
        for (let columns = 1; columns <= count; columns++) {
            const rows = Math.ceil(count / columns), side = Math.min((width - gap * (columns - 1)) / columns, (height - gap * (rows - 1)) / rows);
            if (side > best.side + 0.5) best = { columns, rows, side };
        }
        return best;
    }
    readonly property var shown: kinds.slice(0, grid.columns * grid.rows)
    readonly property real cellWidth: Math.min((width - gap * (grid.columns - 1)) / grid.columns, tall ? 64 * Theme.textScale : width)
    readonly property real cellHeight: round || tall ? (height - gap * (grid.rows - 1)) / grid.rows : Math.min(labels ? labelled : 44 * Theme.textScale, (height - gap * (grid.rows - 1)) / grid.rows)

    function openAt(x: real, y: real): void { // The nearest one, so that the gaps count too
        let best = null, least = Infinity;
        for (let i = 0; i < levels.count; i++) {
            const one = levels.itemAt(i), away = !one || one.gone ? Infinity : Math.hypot(Math.max(one.x - x, 0, x - one.x - one.width), Math.max(one.y - y, 0, y - one.y - one.height));
            if (away < least) { best = one; least = away; }
        }
        best?.source.open?.();
    }
    Repeater {
        id: levels
        model: kept.model
        Item {
            id: level
            required property string kind
            required property int place
            required property bool gone
            readonly property int line: Math.floor(place / root.grid.columns)
            readonly property int inLine: Math.min(root.grid.columns, root.shown.length - line * root.grid.columns)
            readonly property var source: root.sources[kind]
            readonly property bool editable: source.set !== undefined && source.ready
            readonly property bool slides: root.sliding && source.set !== undefined
            readonly property color tone: root.toneOf(kind)
            property real wanted: 0 // While it is dragged: the brightness of a monitor answers late
            readonly property real value: Math.max(0, Math.min(1, hand.pressed ? wanted : source.value))
            readonly property string percent: source.ready ? `${Math.round(value * 100)} %` : "–"
            readonly property string icon: source.icon
            // Where a press means a value
            property real trackFrom: 0
            property real trackWidth: width
            property real trackTop: 0
            property real trackHeight: height
            function change(to: real): void {
                wanted = Math.max(0, Math.min(1, to));
                source.set(wanted);
            }
            WidgetSpot {
                id: spot
                rows: kept
                kind: level.kind
                gone: level.gone
                target: Qt.rect((root.width - level.inLine * root.cellWidth - (level.inLine - 1) * root.gap) / 2 + level.place % root.grid.columns * (root.cellWidth + root.gap),
                    (root.height - root.grid.rows * root.cellHeight - (root.grid.rows - 1) * root.gap) / 2 + level.line * (root.cellHeight + root.gap), root.cellWidth, root.cellHeight)
            }
            x: spot.x
            y: spot.y
            width: spot.width
            height: spot.height
            scale: spot.grown
            opacity: Math.max(0, Math.min(1, spot.presence)) * (source.ready ? 1 : Theme.disabledOpacity)
            Accessible.role: editable ? Accessible.Slider : Accessible.ProgressBar
            Accessible.name: `${source.name}, ${percent}`
            Accessible.ignored: slides // The slider says it all
            Accessible.onPressAction: source.open?.()
            Accessible.onIncreaseAction: if (editable) change(source.value + 0.05)
            Accessible.onDecreaseAction: if (editable) change(source.value - 0.05)

            Loader {
                id: body
                anchors.fill: parent
                sourceComponent: root.round ? dial : root.tall ? standing : lying
            }
            MouseArea { // Over the slider of the kit only for the wheel
                id: hand
                anchors.fill: parent
                enabled: level.editable
                acceptedButtons: root.sliding ? Qt.NoButton : Qt.LeftButton
                preventStealing: true
                cursorShape: root.sliding ? undefined : Qt.PointingHandCursor
                function follow(x: real, y: real): void {
                    if (root.tall) return level.change(1 - (y - level.trackTop) / level.trackHeight);
                    if (!root.round) return level.change((x - level.trackFrom) / level.trackWidth);
                    const turn = (Math.atan2(x - width / 2, height / 2 - y) * 180 / Math.PI + 360) % 360, part = root.shape === "ring" ? turn / 360 : ((turn - 225 + 360) % 360) / 270;
                    if (part > 1 && !dragging) return level.change(part < 1.17 ? 1 : 0); // The opening of the arc
                    if (dragging && (part > 1 || Math.abs(part - level.wanted) > 0.5)) return level.change(level.wanted > 0.5 ? 1 : 0); // Not from the end to the beginning
                    level.change(part);
                }
                property bool dragging: false
                property bool aside: false // It has begun on the symbol: a press turns the sound off or opens more, only a drag changes the level
                property point start
                function onSymbol(x: real, y: real): bool {
                    if (root.round) return Math.hypot(x - width / 2, y - height / 2) < Math.min(width, height) * 0.3;
                    return (level.source.press ?? level.source.open) !== undefined && (root.tall ? y > height - 36 * Theme.textScale : x < 32 * Theme.textScale);
                }
                onPressed: event => {
                    dragging = false;
                    level.wanted = level.source.value;
                    start = Qt.point(event.x, event.y);
                    aside = onSymbol(event.x, event.y);
                    if (!aside) follow(event.x, event.y);
                }
                onPositionChanged: event => {
                    if (!dragging && Math.hypot(event.x - start.x, event.y - start.y) < 4) return;
                    dragging = true;
                    follow(event.x, event.y);
                }
                onClicked: if (aside && !dragging) (level.source.press ?? level.source.open)?.()
                property real rolled: 0
                onWheel: event => {
                    rolled += event.angleDelta.y || event.angleDelta.x;
                    const steps = Math.trunc(rolled / 60);
                    if (!steps) return;
                    rolled -= steps * 60;
                    level.change(level.source.value + steps * 0.02);
                }
            }

            component Symbol: SIcon { property bool big: false; name: level.icon; size: Math.round((big ? 28 : 20) * Math.max(1, Theme.textScale)); filled: true; renderType: Text.NativeRendering }
            component Percent: SText { visible: root.percents; text: root.tall && level.width < 34 * Theme.textScale ? level.percent.replace(" %", "") : level.percent; font { pixelSize: root.smallText; features: ({ tnum: 1 }) } weight: 600 }
            component Mark: Item { // The symbol. Of a sound it turns it off
                width: button.width
                height: button.height
                WidgetButton {
                    id: button
                    visible: level.source.press !== undefined
                    icon: level.icon
                    label: level.source.name
                    enabled: level.source.ready
                    opacity: 1
                    onClicked: if (!quick.held) level.source.press()
                    WidgetMenuSpot { id: quick; anchors.fill: parent; widget: root.widget; kind: level.source.menu ?? ""; control: button }
                }
                Symbol { visible: !button.visible; anchors.centerIn: parent }
            }
            component Meter: WidgetIndicator {
                value: level.value
                glass: root.glass
                widget: root.widget
                tint: level.tone
                ramp: root.color === "ramp"
                lowIsBad: level.source.lowIsBad ?? false
                animates: !hand.pressed && (level.editable || (level.source.animates ?? false))
                label: level.source.name
            }
            component Knob: SSlider {
                id: slider
                readonly property real said: level.source.value
                onSaidChanged: if (!editing) value = said // A drag breaks the binding
                onEditingChanged: if (!editing) value = said // The protection against a sudden loud sound may have refused it
                Component.onCompleted: value = said
                controlSize: level.width < 200 && !root.tall ? "small" : "regular"
                enabled: level.source.ready
                opacity: 1 // The whole line is dim already
                labelsHidden: true
                text: level.source.name
                tint: level.tone
                surface: Theme.raisedBg
                design: root.glass ? "glass" : "plain"
                backdrop: root.widget.backdrop
                onEdited: to => level.source.set(to)
                // Labels only where the row is high enough, without them the marks stay
                readonly property bool marked: (root.tall || width >= 100 * Theme.textScale) && (root.extras.includes("ticks") || root.extras.includes("labels"))
                readonly property int parts: !root.extras.includes("steps") ? 4 : root.tall || level.width >= 200 * Theme.textScale ? 10 : 5
                step: root.extras.includes("steps") ? 0.1 : 0
                showsTicks: false
                ticks: !marked ? [] : Array.from({ length: parts + 1 }, (_, i) => ({ value: i / parts, label: root.labels && (parts === 4 || i % 5 === 0) ? `${Math.round(i / parts * 100)} %` : "" }))
                neutralValue: root.extras.includes("middle") && (thumbVisible || !root.glass) ? 0.5 : null
                thumbVisible: !root.extras.includes("bare")
                readonly property bool ended: root.extras.includes("ends") && (vertical ? height >= 130 * Theme.textScale : width >= 130 * Theme.textScale)
                minimumIcon: ended ? "remove" : ""
                maximumIcon: ended ? "add" : ""
                Timer { id: refused; interval: 1500; onTriggered: if (!slider.editing) slider.value = slider.said } // A monitor answers late
                WidgetVivid {
                    readonly property real end: slider.ended ? 24 : 0
                    readonly property real across: Math.max(slider.thumbHeight, slider.trackWidth) + 4
                    widget: root.widget
                    x: slider.vertical ? (slider.width - width) / 2 : end
                    y: slider.vertical ? end : slider.hasTickLabels ? slider.thumbHeight / 2 + 4 - height / 2 : (slider.height - height) / 2
                    width: slider.vertical ? across : slider.width - end * 2
                    height: slider.vertical ? slider.height - end * 2 : across
                }
                Repeater { // The kit only draws them
                    model: slider.ended ? [-1, 1] : []
                    MouseArea {
                        required property int modelData
                        x: slider.vertical || modelData < 0 ? 0 : slider.width - width
                        y: slider.vertical && modelData < 0 ? slider.height - height : 0
                        width: slider.vertical ? slider.width : 24
                        height: slider.vertical ? 24 : slider.height
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            slider.set(slider.value + modelData * slider.jump);
                            refused.restart();
                        }
                    }
                }
            }
            Component {
                id: lying
                Item {
                    id: row
                    Binding { target: level; property: "trackFrom"; value: place.x }
                    Binding { target: level; property: "trackWidth"; value: place.width }
                    readonly property real lift: root.labels && level.slides ? -7 : 0 // To the track: the percentages hang below it
                    Mark { id: symbol; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: row.lift } }
                    Percent { id: number; anchors { right: parent.right; verticalCenter: parent.verticalCenter; verticalCenterOffset: row.lift } width: visible ? Math.round(40 * Theme.textScale) : 0; horizontalAlignment: Text.AlignRight }
                    Loader {
                        id: place
                        anchors { left: symbol.right; leftMargin: 6; right: number.left; rightMargin: number.visible ? 4 : 0; verticalCenter: parent.verticalCenter }
                        sourceComponent: level.slides ? knob : meter
                    }
                    Component { id: knob; Knob { thickness: root.shape === "thick" ? Math.min((level.width < 200 ? 24 : 32) * Theme.textScale, level.height - 4) : 0 } }
                    Component { id: meter; Meter { shape: root.sliding ? "bar" : root.shape; big: root.shape === "thick" } }
                }
            }
            Component {
                id: standing
                Item {
                    Binding { target: level; property: "trackTop"; value: place.y }
                    Binding { target: level; property: "trackHeight"; value: place.height }
                    Percent { id: number; visible: root.percents && level.height >= 110 * Theme.textScale; width: parent.width; height: visible ? Math.ceil(root.smallText * 1.3) : 0; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9 }
                    Loader {
                        id: place
                        anchors { top: number.bottom; topMargin: number.visible ? 4 : 0; bottom: symbol.visible ? symbol.top : parent.bottom; bottomMargin: symbol.visible ? 2 : 0; horizontalCenter: parent.horizontalCenter }
                        sourceComponent: level.slides ? knob : meter
                    }
                    Mark { id: symbol; visible: level.height >= 74 * Theme.textScale; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } }
                    Component { id: knob; Knob { vertical: true; thickness: root.shape === "columns" ? Math.min(32 * Theme.textScale, level.width, place.height * 0.4) : 0 } }
                    Component { id: meter; Meter { shape: "column"; big: root.shape === "columns" } }
                }
            }
            Component {
                id: dial
                Meter {
                    id: face
                    readonly property real side: Math.min(width, height)
                    readonly property bool big: side >= 120 * Theme.textScale
                    readonly property bool roomy: side >= 62 * Theme.textScale && root.percents
                    shape: root.shape
                    WidgetMenuSpot { anchors.fill: parent; widget: root.widget; kind: level.source.menu ?? "" }
                    Symbol {
                        big: face.big
                        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: !face.roomy ? 0 : face.big ? -face.side * 0.13 : -8 * Theme.textScale }
                    }
                    Percent {
                        visible: face.roomy
                        font.pixelSize: face.big ? Math.round(face.side * 0.15) : root.smallText
                        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: face.big ? face.side * 0.08 : 11 * Theme.textScale }
                    }
                }
            }
        }
    }
}
