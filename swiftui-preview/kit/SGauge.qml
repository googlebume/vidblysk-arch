import QtQuick

/**
 * Gauge(value:in:) { label } currentValueLabel, minimumValueLabel, maximumValueLabel.
 * gaugeStyle: automatic/linearCapacity, accessoryLinear, accessoryLinearCapacity, accessoryCircular, accessoryCircularCapacity, circular (a large dial).
 * `design: "glass"` with a `backdrop`: liquid in a glass tube, for the capacity styles.
 * `open`: accessoryCircularCapacity as an arc with an opening at the bottom.
 * `colors`: .tint(Gradient(colors:)). `needle`: a hand instead of the dot, for the circular ones.
 */
Item {
    id: root
    property real value: 0
    property real from: 0
    property real to: 1
    property string gaugeStyle: "automatic"
    property string label
    property string icon // Instead of the label in the opening of a circular gauge
    property string currentValueLabel
    property string minimumValueLabel
    property string maximumValueLabel
    property color tint: Theme.accent
    property var colors: []
    property bool needle: false
    property bool open: false
    property string controlSize: "regular"
    property string design: "plain" // or "glass", for a gauge over a picture
    property Item backdrop: null // What the glass bends. Must not contain the gauge
    property bool animateChanges: true // false: a new value is at its place at once. For a live reading, which would else draw without a pause
    property real diameter: 0 // Of a circular one, instead of `controlSize`
    readonly property bool roomy: design === "glass" && capacity
    readonly property bool glassy: roomy && backdrop !== null && Theme.liquidGlass
    readonly property bool overPicture: roomy && backdrop !== null && !glassy // Contrast or no transparency: the picture must not show through
    readonly property color groove: overPicture ? Theme.overPicture(Theme.track) : Theme.track
    readonly property alias liquidTrack: liquidTrack.item

    readonly property real minimumValue: from // Read by Accessible
    readonly property real maximumValue: to
    readonly property real fraction: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0
    readonly property bool round: gaugeStyle === "accessoryCircular" || gaugeStyle === "accessoryCircularCapacity" || gaugeStyle === "circular"
    readonly property bool capacity: gaugeStyle === "automatic" || gaugeStyle === "linearCapacity" || gaugeStyle.endsWith("Capacity")
    readonly property bool accessory: gaugeStyle.startsWith("accessory")
    readonly property var m: Theme.metrics(controlSize)
    readonly property var stops: colors.length ? colors : [tint, tint]
    property real shown: fraction
    Behavior on shown { enabled: root.animateChanges; SSpring { response: 0.5; dampingFraction: root.needle ? 0.7 : 0.9; epsilon: 0.0005 } }

    Accessible.role: Accessible.ProgressBar
    Accessible.name: label
    Accessible.description: [currentValueLabel, minimumValueLabel, maximumValueLabel].filter(t => t).join(", ")
    implicitWidth: round ? dial.size : 220
    implicitHeight: round ? dial.size : lines.implicitHeight
    function sample(t: real): color {
        const at = Math.max(0, Math.min(1, t)) * (stops.length - 1), i = Math.max(0, Math.min(stops.length - 2, Math.floor(at)));
        return stops.length === 1 ? Qt.color(stops[0]) : Theme.mix(Qt.color(stops[i]), Qt.color(stops[i + 1]), at - i);
    }
    component Ramp: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: root.sample(0) }
        GradientStop { position: 0.25; color: root.sample(0.25) }
        GradientStop { position: 0.5; color: root.sample(0.5) }
        GradientStop { position: 0.75; color: root.sample(0.75) }
        GradientStop { position: 1; color: root.sample(1) }
    }

    Column {
        id: lines
        visible: !root.round
        width: parent.width
        spacing: 4
        SText { visible: root.label !== "" && !root.accessory; text: root.label; font.pixelSize: root.m.font; width: parent.width; elide: Text.ElideRight }
        Item {
            width: parent.width
            height: Math.max(rail.height + 4, low.height, high.height)
            SText { id: low; text: root.minimumValueLabel; visible: text !== ""; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.m.font - 1; level: "secondary"; font.features: ({ tnum: 1 }) }
            SText { id: high; text: root.maximumValueLabel; visible: text !== ""; anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: root.m.font - 1; level: "secondary"; font.features: ({ tnum: 1 }) }
            Rectangle {
                id: rail
                readonly property real start: low.visible ? low.width + 7 : 0
                x: start
                width: Math.max(20, parent.width - start - (high.visible ? high.width + 7 : 0))
                height: ((root.roomy ? { mini: 8, small: 10, regular: 14, large: 18, extraLarge: 24 } : { mini: 4, small: 5, regular: 7, large: 9, extraLarge: 12 })[root.controlSize] ?? 7) + (root.accessory ? 1 : 0)
                anchors.verticalCenter: parent.verticalCenter
                radius: height / 2
                color: root.capacity && !root.glassy ? root.groove : "transparent"
                gradient: root.capacity ? null : full
                Ramp { id: full }
                Item { // The gradient belongs to the whole range, the fill uncovers it
                    visible: root.capacity && !root.glassy
                    width: Math.max(root.shown > 0 ? parent.height : 0, parent.width * root.shown)
                    height: parent.height
                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: root.sample(0) }
                            GradientStop { position: 0.25; color: root.sample(root.shown * 0.25) }
                            GradientStop { position: 0.5; color: root.sample(root.shown * 0.5) }
                            GradientStop { position: 0.75; color: root.sample(root.shown * 0.75) }
                            GradientStop { position: 1; color: root.sample(root.shown) }
                        }
                    }
                }
                Rectangle { // The place on the range: a dot with a gap around it
                    visible: !root.capacity
                    width: rail.height + 6
                    height: width
                    radius: width / 2
                    x: root.shown * (rail.width - rail.height) + rail.height / 2 - width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.label
                    border.width: 3
                    border.color: Theme.groupedBg
                }
            }
        }
        SText { visible: text !== "" && !root.accessory; text: root.currentValueLabel; font.pixelSize: root.m.font - 1; level: "secondary"; font.features: ({ tnum: 1 }); width: parent.width; elide: Text.ElideRight }
    }

    Item {
        id: dial
        readonly property bool big: root.gaugeStyle === "circular"
        readonly property real size: root.diameter > 0 ? root.diameter : Math.round((big ? ({ mini: 80, small: 100, regular: 130, large: 170, extraLarge: 220 })[root.controlSize] ?? 130 : ({ mini: 36, small: 46, regular: 58, large: 74, extraLarge: 96 })[root.controlSize] ?? 58) * Math.max(1, Theme.textScale * 0.9))
        readonly property bool whole: root.gaugeStyle === "accessoryCircularCapacity"
        readonly property real line: big ? size * 0.075 : size * (root.roomy ? 0.17 : 0.1)
        readonly property bool gap: !whole || root.open
        readonly property real cap: whole && root.open ? line / (size - line) * 180 / Math.PI : 0 // A pool has its round ends inside of the range
        readonly property real start: gap ? -135 : 0
        readonly property real range: gap ? 270 : 360
        readonly property bool hasEnds: gap && (root.minimumValueLabel !== "" || root.maximumValueLabel !== "")
        visible: root.round
        width: size
        height: size
        SProgressRing {
            anchors.fill: parent
            visible: !root.glassy
            thickness: dial.line
            from: dial.start + dial.cap
            sweep: dial.range - dial.cap * 2
            color: dial.whole ? root.groove : root.tint
            colors: dial.whole ? [] : root.colors
        }
        SProgressRing {
            anchors.fill: parent
            visible: dial.whole && !root.glassy
            thickness: dial.line
            from: dial.start + dial.cap
            sweep: root.shown > 0 ? Math.max(0.02, dial.range * root.shown - dial.cap * 2) : 0
            color: root.sample(root.shown)
            colors: root.colors
            gradientSweep: dial.range
        }
        Repeater { // Marks of the large dial
            model: dial.big ? 11 : 0
            Item {
                required property int index
                anchors.fill: parent
                rotation: dial.start + dial.range * index / 10
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: dial.line + 4; width: 1.5; height: parent.index % 5 ? 4 : 8; radius: 1; color: parent.index % 5 ? Theme.label3 : Theme.label2 }
            }
        }
        Item { // The dot runs on the ring, the needle turns around the middle
            visible: !dial.whole
            anchors.fill: parent
            rotation: dial.start + dial.range * root.shown
            Rectangle {
                visible: !root.needle
                anchors.horizontalCenter: parent.horizontalCenter
                y: dial.line / 2 - height / 2
                width: dial.line * 1.05 + 5
                height: width
                radius: width / 2
                color: Theme.label
                border.width: 2.5
                border.color: Theme.groupedBg
            }
            Rectangle {
                visible: root.needle
                anchors.horizontalCenter: parent.horizontalCenter
                y: dial.line + dial.size * 0.05
                width: Math.max(2, dial.size * 0.022)
                height: dial.size / 2 - y + dial.size * 0.06
                radius: width / 2
                color: Theme.red
            }
        }
        Rectangle { visible: root.needle && !dial.whole; anchors.centerIn: parent; width: dial.size * 0.085; height: width; radius: width / 2; color: Theme.label }
        SText { // The value: in the middle, under the hub when there is a needle
            text: root.currentValueLabel
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.needle ? dial.size * 0.6 : (dial.size - height) / 2
            width: dial.size - dial.line * 2 - 6
            height: implicitHeight
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: dial.size * (root.needle ? 0.15 : dial.big ? 0.22 : 0.28)
            font.weight: 600
            font.features: ({ tnum: 1 })
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 7
        }
        SText {
            visible: dial.gap && !dial.hasEnds && root.icon === ""
            text: root.label
            anchors.horizontalCenter: parent.horizontalCenter
            y: dial.size - height
            width: dial.size * 0.62
            height: implicitHeight
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Math.max(8, dial.size * (dial.big ? 0.1 : 0.17))
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 7
            level: "secondary"
        }
        SIcon { visible: dial.gap && !dial.hasEnds && root.icon !== ""; name: root.icon; anchors.horizontalCenter: parent.horizontalCenter; y: dial.size - height; size: dial.size * 0.24; filled: true; color: Theme.label2 }
        Repeater {
            model: dial.hasEnds ? [root.minimumValueLabel, root.maximumValueLabel] : []
            SText {
                required property string modelData
                required property int index
                text: modelData
                style: "caption"
                font.pixelSize: Math.max(8, dial.size * (dial.big ? 0.09 : 0.16))
                level: "secondary"
                x: dial.size * (index ? 0.635 : 0.365) - width / 2
                y: dial.size * 0.98 - height
            }
        }
    }
    Loader {
        id: liquidTrack
        active: root.glassy
        parent: root.round ? dial : rail
        anchors.fill: parent
        z: -1
        sourceComponent: SLiquidTrack {
            backdrop: root.backdrop
            half: (root.round ? dial.line : height) / 2
            ring: root.round ? width / 2 - half : 0
            turn: root.round ? dial.range / 360 : 1
            fraction: root.fraction
            animateChanges: root.animateChanges
            paints: root.stops.length <= 4 ? root.stops : [0, 1, 2, 3].map(i => root.sample(i / 3)) // The shader takes four
        }
    }
}
