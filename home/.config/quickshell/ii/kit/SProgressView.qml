import QtQuick

/**
 * ProgressView(value:total:) { label } currentValueLabel: { … }. Without a value it is indeterminate.
 * progressViewStyle: automatic/linear, circular. `interval: [start, end]` is ProgressView(timerInterval:countsDown:).
 * `design: "glass"` with a `backdrop`: every increase sends a drop that melts into the fill; without a value drops chase.
 * phase: running, stalled, failed, finished; `message` explains what to do about it.
 */
Item {
    id: root
    property var value: null // null: unknown
    property real total: 1
    property string progressViewStyle: "automatic"
    property string label
    property string currentValueLabel
    property string message
    property string phase: "running"
    property var interval: null // [Date, Date]
    property bool countsDown: true
    property string controlSize: "regular"
    property color tint: Theme.accent
    property string design: "plain" // or "glass", for a progress over a picture
    property Item backdrop: null // What the glass bends. Must not contain the progress
    readonly property bool roomy: design === "glass"
    readonly property bool glassy: roomy && backdrop !== null && Theme.liquidGlass
    readonly property bool overPicture: roomy && backdrop !== null && !glassy // Contrast or no transparency: the picture must not show through
    readonly property color groove: overPicture ? Theme.overPicture(Theme.track) : Theme.track
    readonly property alias liquidTrack: liquidTrack.item
    readonly property bool circular: progressViewStyle === "circular"
    readonly property bool indeterminate: value === null && !interval
    readonly property real fraction: phase === "finished" ? 1 : interval ? clock.part : value === null || total <= 0 ? 0 : Math.max(0, Math.min(1, value / total))
    readonly property color ink: phase === "failed" ? Theme.destructive : phase === "finished" ? Theme.success : phase === "stalled" ? Theme.orange : tint
    readonly property string valueText: message !== "" && phase !== "running" ? message : currentValueLabel !== "" ? currentValueLabel : interval ? clock.text : ""
    readonly property string phaseIcon: ({ stalled: "pause_circle", failed: "error", finished: "check_circle" })[phase] ?? ""
    readonly property var m: Theme.metrics(controlSize)
    readonly property real barHeight: (roomy ? { mini: 8, small: 10, regular: 14, large: 18, extraLarge: 24 } : { mini: 3, small: 4, regular: 6, large: 8, extraLarge: 10 })[controlSize] ?? 6
    readonly property real ringSize: (roomy ? { mini: 20, small: 28, regular: 44, large: 60, extraLarge: 84 } : { mini: 12, small: 16, regular: 32, large: 44, extraLarge: 64 })[controlSize] ?? 32
    readonly property bool moving: visible && indeterminate && phase === "running"
    // Read by Accessible
    readonly property real minimumValue: 0
    readonly property real maximumValue: 1
    Accessible.role: Accessible.ProgressBar
    Accessible.name: label || Theme.tr("Перебіг")
    Accessible.description: indeterminate ? valueText : `${Math.round(fraction * 100)} % ${valueText}`
    implicitWidth: circular ? Math.max(ringSize, title.implicitWidth, note.implicitWidth) : 220
    implicitHeight: body.implicitHeight

    QtObject {
        id: clock
        property real now: Date.now()
        readonly property real start: root.interval ? Number(root.interval[0]) : 0
        readonly property real end: root.interval ? Number(root.interval[1]) : 1
        readonly property real passed: Math.max(0, Math.min(1, (now - start) / Math.max(1, end - start)))
        readonly property real part: root.countsDown ? 1 - passed : passed
        readonly property string text: {
            const s = Math.ceil(Math.max(0, root.countsDown ? end - now : Math.min(now, end) - start) / 1000 - 0.001), two = n => String(n).padStart(2, "0");
            return (s >= 3600 ? Math.floor(s / 3600) + ":" + two(Math.floor(s / 60) % 60) : Math.floor(s / 60)) + ":" + two(s % 60);
        }
    }
    onIntervalChanged: clock.now = Date.now()
    Timer { interval: 200; repeat: true; running: root.interval !== null && root.visible && clock.passed < 1 && root.phase === "running"; triggeredOnStart: true; onTriggered: clock.now = Date.now() }

    Column {
        id: body
        width: parent.width
        spacing: 5
        SText { id: title; visible: root.label !== ""; text: root.label; font.pixelSize: root.m.font; width: parent.width; elide: Text.ElideRight; horizontalAlignment: root.circular ? Text.AlignHCenter : Text.AlignLeft }
        Rectangle { // Bar
            id: bar
            visible: !root.circular
            width: parent.width
            height: root.barHeight
            radius: height / 2
            color: root.glassy ? "transparent" : root.groove
            clip: !root.glassy
            Rectangle {
                property real shown: root.fraction
                visible: !root.indeterminate && shown > 0 && !root.glassy
                width: Math.max(height, parent.width * shown)
                height: parent.height
                radius: height / 2
                color: root.ink
                Behavior on shown { enabled: !root.interval; SSpring { response: 0.45; epsilon: 0.0005 } } // Time goes by in steps of less than a pixel
                Behavior on color { SFade {} }
            }
            Rectangle { // A piece that runs from side to side. With less motion it stays and breathes
                id: runner
                property real t: 0
                visible: root.indeterminate && !root.glassy
                x: root.moving && !Theme.reduceMotion ? -width + (parent.width + width) * t : 0
                width: Theme.reduceMotion || root.phase !== "running" ? parent.width : parent.width * 0.38
                height: parent.height
                radius: height / 2
                color: root.ink
                opacity: root.phase !== "running" ? 0.6 : Theme.reduceMotion ? 0.35 + 0.3 * Math.abs(1 - 2 * t) : 1
                NumberAnimation on t { running: root.moving && !root.circular && !root.glassy; from: 0; to: 1; duration: (Theme.reduceMotion ? 2400 : 1300) * Theme.slow; loops: Animation.Infinite; easing.type: Easing.InOutSine }
            }
        }
        Item { // Ring
            id: circle
            visible: root.circular
            width: root.ringSize
            height: root.ringSize
            anchors.horizontalCenter: root.circular ? parent.horizontalCenter : undefined
            SSpinner { anchors.fill: parent; visible: root.indeterminate && !root.glassy; size: root.ringSize; running: root.moving && root.circular && !root.glassy; color: root.phase === "running" ? Theme.label2 : root.ink }
            SProgressRing { anchors.fill: parent; visible: !root.indeterminate && !root.glassy; thickness: root.ringSize * 0.13; color: root.groove }
            SProgressRing {
                property real shown: root.fraction
                anchors.fill: parent
                visible: !root.indeterminate && !root.glassy
                thickness: root.ringSize * 0.13
                sweep: 360 * shown
                color: root.ink
                Behavior on shown { enabled: !root.interval; SSpring { response: 0.45; epsilon: 0.0005 } } // Time goes by in steps of less than a pixel
            }
        }
        Row {
            id: note
            visible: root.valueText !== ""
            spacing: 4
            width: root.circular ? undefined : parent.width
            anchors.horizontalCenter: root.circular ? parent.horizontalCenter : undefined
            SIcon { visible: root.phaseIcon !== ""; name: root.phaseIcon; size: root.m.icon - 2; filled: true; color: root.ink; height: words.height / words.lineCount }
            SText {
                id: words
                text: root.valueText
                font.pixelSize: root.m.font - 1
                font.features: ({ tnum: 1 })
                level: "secondary"
                width: root.circular ? implicitWidth : Math.min(implicitWidth, root.width - (root.phaseIcon ? root.m.icon + 2 : 0))
                wrapMode: root.circular ? Text.NoWrap : Text.WordWrap
            }
        }
    }
    Loader {
        id: liquidTrack
        active: root.glassy
        parent: root.circular ? circle : bar
        anchors.fill: parent
        sourceComponent: SLiquidTrack {
            property color ink: root.ink
            Behavior on ink { SFade {} }
            kind: root.indeterminate && root.phase === "running" ? "chase" : "progress"
            backdrop: root.backdrop
            half: root.circular ? Math.max(3, root.ringSize * 0.1) : height / 2
            ring: root.circular ? root.ringSize / 2 - half : 0
            fraction: root.indeterminate ? 1 : root.fraction
            calm: root.phase === "stalled" || root.phase === "failed"
            paints: [ink]
        }
    }
}
