import QtQuick

/**
 * NSLevelIndicator. levelStyle: discreteCapacity (whole segments), continuousCapacity, relevancy.
 * Changes its color at `warningValue` and `criticalValue`; if warning is above critical, low values are the bad ones.
 * `design: "glass"` with a `backdrop`: filled cells melt into one body.
 * `tiered`: every part keeps the color of its own range.
 */
Item {
    id: root
    property real value: 0
    property real from: 0
    property real to: 10
    property var warningValue: null
    property var criticalValue: null
    property bool tiered: false
    property string levelStyle: "discreteCapacity"
    property string controlSize: "regular"
    property string label
    property color tint: Theme.success
    property string design: "plain" // or "glass", for an indicator over a picture
    property Item backdrop: null // What the glass bends. Must not contain the indicator
    property bool animateChanges: true // false: a new value is at its place at once. For a live reading, which would else draw without a pause
    readonly property bool roomy: design === "glass" && levelStyle !== "relevancy"
    readonly property bool glassy: roomy && backdrop !== null && Theme.liquidGlass
    readonly property bool overPicture: roomy && backdrop !== null && !glassy // Contrast or no transparency: the picture must not show through
    readonly property color groove: overPicture ? Theme.overPicture(Theme.track) : Theme.track
    readonly property alias liquidTrack: liquidTrack.item
    readonly property real minimumValue: from // Read by Accessible
    readonly property real maximumValue: to
    readonly property int count: Math.max(1, Math.round(to - from))
    readonly property real fraction: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0
    readonly property int filled: Math.round(fraction * count)
    readonly property bool lowIsBad: warningValue !== null && criticalValue !== null && warningValue > criticalValue
    readonly property color level: colorAt(value)
    function colorAt(v: real): color {
        const past = limit => limit !== null && (lowIsBad ? v <= limit : v >= limit);
        return past(criticalValue) ? Theme.red : past(warningValue) ? Theme.yellow : tint;
    }
    Accessible.role: Accessible.ProgressBar
    Accessible.name: label
    Accessible.description: `${value} / ${to}`
    implicitWidth: 180
    implicitHeight: (roomy ? { mini: 12, small: 15, regular: 20, large: 26, extraLarge: 32 } : { mini: 8, small: 10, regular: 14, large: 18, extraLarge: 22 })[controlSize] ?? 14

    Row {
        visible: root.levelStyle === "discreteCapacity" && !root.glassy
        spacing: 2
        Repeater {
            model: root.levelStyle === "discreteCapacity" && !root.glassy ? root.count : 0
            Rectangle {
                required property int index
                width: Math.max(1, (root.width - 2 * (root.count - 1)) / root.count)
                height: root.height
                radius: Math.min(3, width / 2)
                color: index < root.filled ? (root.tiered ? root.colorAt(root.from + index + 1) : root.level) : root.groove
                border.width: Theme.increaseContrast ? 1 : 0
                border.color: Theme.controlBorder
                Behavior on color { enabled: root.animateChanges; SFade {} }
            }
        }
    }
    Rectangle {
        visible: root.levelStyle === "continuousCapacity" && !root.glassy
        anchors.fill: parent
        radius: Math.min(4, height / 2)
        color: root.groove
        border.width: Theme.increaseContrast ? 1 : 0
        border.color: Theme.controlBorder
        Rectangle {
            property real shown: root.fraction
            width: parent.width * shown
            height: parent.height
            radius: parent.radius
            color: root.level
            Behavior on shown { enabled: root.animateChanges; SSpring { response: 0.4; epsilon: 0.0005 } }
            Behavior on color { enabled: root.animateChanges; SFade {} }
        }
    }
    Loader {
        id: liquidTrack
        active: root.glassy
        anchors.fill: parent
        sourceComponent: SLiquidTrack {
            id: glass
            readonly property bool discrete: root.levelStyle === "discreteCapacity"
            readonly property var tiers: { // Where the color changes, in cells
                const list = [{ at: 0, color: root.colorAt(root.from + 1) }];
                for (let i = 1; i < root.count; i++) { const c = root.colorAt(root.from + i + 1); if (!Qt.colorEqual(c, list[list.length - 1].color)) list.push({ at: i / root.count, color: c }); }
                return list;
            }
            property color ink: root.level
            Behavior on ink { enabled: root.animateChanges; SFade {} }
            backdrop: root.backdrop
            animateChanges: root.animateChanges
            cells: discrete ? root.count : 0
            corner: Math.min(height * 0.34, width / root.count / 2)
            leadX: width / root.count / 2 - 1
            fraction: discrete ? root.filled / root.count : root.fraction
            hard: root.tiered && discrete
            paints: hard ? tiers.map(t => t.color) : [ink]
            stops: hard ? tiers.map(t => t.at) : []
        }
    }
    Item { // Thin lines, as in the results of a search
        id: lines
        property real shown: root.fraction
        visible: root.levelStyle === "relevancy"
        width: root.width * shown
        height: root.height
        clip: true
        Behavior on shown { enabled: root.animateChanges; SSpring { response: 0.4; epsilon: 0.0005 } }
        Row { spacing: 1; Repeater { model: lines.visible ? Math.floor(root.width / 3) : 0; Rectangle { width: 2; height: root.height; color: Theme.label2 } } }
    }
}
