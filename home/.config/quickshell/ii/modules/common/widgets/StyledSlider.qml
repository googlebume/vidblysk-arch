pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.kit
import qs.modules.common
import "dim.js" as Dim

/**
 * Slider(value:in:step:). A Qt Slider outside, so `value` keeps its bindings, and the knob, the movement and the liquid of the kit
 * inside. The liquid is made only while the knob is held. `configuration` is the thickness: from M on the knob lies in the bar,
 * as the volume of Control Center.
 */
Slider {
    id: root
    enum Configuration {
        Wavy = 4,
        XS = 12,
        S = 18,
        M = 30,
        L = 42,
        XL = 72
    }
    property var configuration: StyledSlider.Configuration.S
    readonly property bool tall: configuration >= StyledSlider.Configuration.M

    property color highlightColor: Theme.accent
    property color trackColor: Theme.track
    property real trackWidth: tall ? configuration : 6
    property real trackRadius: trackWidth / 2
    property real handleMargins: tall ? trackWidth / 14 : 0
    property real handleHeight: tall ? trackWidth - handleMargins * 2 : 16
    property real handleWidth: handleHeight * 39 / 24 // Of SLiquidKnob
    readonly property real handleTravel: availableWidth - handleWidth
    property real effectiveDraggingWidth: width - leftPadding - rightPadding
    property list<real> dividerValues: [] // Tick marks
    // The Material look had these. They are still set in some places
    property list<real> stopIndicatorValues: []
    property color handleColor: highlightColor

    property bool usePercentTooltip: true
    property string tooltipContent: usePercentTooltip ? `${Math.round(((value - from) / (to - from)) * 100)}%` : `${Math.round(value)}`

    from: 0
    to: 1
    padding: 0
    leftPadding: handleMargins
    rightPadding: handleMargins
    Layout.fillWidth: true
    opacity: Dim.opacity(this, Theme.disabledOpacity)

    onPressedChanged: if (pressed) pour(); else Qt.callLater(dry)
    onMoved: if (!finger.active) { linger.restart(); pour(); motion.fly(); } // Keys and the wheel hold the knob only for a moment
    function pour(): void { if (Theme.liquidGlass && visible) liquid.active = true; }
    function dry(): void { if (!pressed && !motion.running && !lens.lifted && !liquid.item?.active) liquid.active = false; }
    // increase() keeps the binding of `value`, an assignment would not
    function step(times: int): void {
        const before = value;
        for (let i = 0; i < Math.abs(times); i++) {
            const last = value;
            if (times > 0) increase(); else decrease();
            if (value === last) break;
        }
        if (value !== before) moved();
    }
    Keys.onPressed: event => {
        const page = Math.max(1, stepSize > 0 ? Math.round((to - from) / stepSize / 10) : 2);
        const times = ({ [Qt.Key_Home]: -1000, [Qt.Key_End]: 1000, [Qt.Key_PageUp]: page, [Qt.Key_PageDown]: -page })[event.key];
        if (times === undefined) return;
        event.accepted = true;
        step(times);
    }

    PointHandler {
        id: finger
        property bool dragged: false // A click on the track is no drag: the knob springs there, it would be thrown past the place
        onActiveChanged: dragged = false
        onPointChanged: if (active && Math.hypot(point.position.x - point.pressPosition.x, point.position.y - point.pressPosition.y) >= 2) dragged = true
    }
    SForbiddenArea {}
    HoverHandler { cursorShape: finger.dragged && root.pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor }
    SKnobMotion { // Exact under the finger, goes on with the speed of the release
        id: motion
        length: root.handleWidth
        travel: root.handleTravel
        visible: root.visible && (root.Window.window?.visible ?? false)
        opens: true
        held: root.pressed
        target: root.leftPadding + root.visualPosition * root.handleTravel
        grabbed: root.pressed && finger.dragged && root.stepSize <= 0
        onFlyingChanged: if (flying) root.pour()
        onRunningChanged: if (!running) Qt.callLater(root.dry)
    }

    background: Item {
        implicitHeight: root.tall ? root.trackWidth : Appearance.sizes.controlHeight
        Rectangle {
            id: track
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: root.trackWidth
            radius: root.trackRadius
            color: liquid.item ? "transparent" : root.trackColor
            border.width: Theme.increaseContrast ? 1 : 0
            border.color: Theme.controlBorder
            Rectangle {
                visible: !liquid.item
                width: lens.center
                height: parent.height
                radius: parent.radius
                color: root.highlightColor
            }
            Loader {
                id: liquid
                active: false
                anchors.fill: parent
                sourceComponent: SLiquidTrack {
                    kind: "slider"
                    ground: root.trackColor
                    inset: 0
                    leadX: root.tall ? half * 0.62 : root.handleHeight * 0.3
                    leadY: leadX
                    fraction: root.visualPosition
                    held: lens.held
                    target: lens.center
                    paints: [root.highlightColor]
                    onActiveChanged: if (!active) Qt.callLater(root.dry)
                }
            }
        }
        Repeater {
            model: root.dividerValues
            Rectangle {
                required property real modelData
                anchors.verticalCenter: parent.verticalCenter
                x: root.leftPadding + root.handleWidth / 2 + root.handleTravel * (modelData - root.from) / (root.to - root.from) - width / 2
                width: Theme.increaseContrast ? 2 : 1.5
                height: root.tall ? root.trackWidth / 3 : root.trackWidth + 8
                radius: width / 2
                color: Theme.label3
            }
        }
    }

    handle: Item {
        x: motion.position
        y: root.topPadding + (root.availableHeight - height) / 2
        width: root.handleWidth
        height: root.handleHeight
        readonly property real radius: height / 2
        FocusRing { shown: root.visualFocus && !lens.lifted } // Would show inside the lens
        SLiquidKnob {
            id: lens
            readonly property real center: motion.position + width / 2
            anchors.fill: parent
            place: motion.position
            targetX: 0
            held: root.enabled && (root.pressed || motion.flying)
            pull: { // Past the end of the track, after the pointer
                if (!finger.active) return 0;
                const first = root.leftPadding + root.handleWidth / 2, at = finger.point.position.x;
                return rubber(Math.min(0, at - first) + Math.max(0, at - first - root.handleTravel));
            }
            trackHeight: root.trackWidth
            trackLength: root.width
            pool: liquid.item
            fillX: 0
            fillColor: root.highlightColor
            trackColor: root.trackColor
            onLiftedChanged: if (!lifted) Qt.callLater(root.dry)
        }
    }
    Timer { id: linger; interval: 700 } // A step is too short to read the value
    SValueTag { // Goes along with the knob
        knob: root.handle
        reach: (lens.thickness + lens.lensItem.high) / 2
        saying: root.enabled && root.visible && (root.pressed || linger.running || motion.own && motion.flying)
        text: root.tooltipContent
    }
}
