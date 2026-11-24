import QtQuick
import QtQuick.Controls
import qs.kit
import qs.modules.common
import "dim.js" as Dim

/**
 * Toggle(.switch). A Qt Switch outside, so `checked` keeps its bindings, and the knob, the movement and the liquid of the kit inside.
 * A whole SToggle takes four times the memory, it also holds a checkbox, a button and a label. The liquid is made only while the knob is on its way.
 */
Switch {
    id: root
    property real scale: 0.75
    property bool service: false // Turns on something real: a connection, a device, a service, protection. Green as at Apple, preferences keep the accent
    property color activeColor: service ? Appearance.colors.colSwitchOn : Theme.accent
    property color inactiveColor: Theme.track // SLiquidBridge knows a switch by this name

    readonly property bool held: pressed || down || grip.pressed
    readonly property color paint: Theme.windowActive ? activeColor : Theme.selection
    property real knob: 0 // Where the knob has to be: 0 is off, 1 is on
    implicitWidth: 64 * scale
    implicitHeight: 28 * scale
    padding: 0
    opacity: Dim.opacity(this, Theme.disabledOpacity)
    Accessible.role: Accessible.CheckBox
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()

    onHeldChanged: if (held) pour()
    onCheckedChanged: if (!grip.dragged) go(checked ? 1 : 0)
    Component.onCompleted: knob = checked ? 1 : 0
    function go(place: real): void {
        if (place === knob) return;
        pour(); // First, so that the liquid starts from the old place
        if (lens.lifted) motion.fly(); // A click is shorter than the lens takes to swell
        knob = place;
    }
    function pour(): void { if (Theme.liquidGlass && visible) liquid.active = true; }
    function dry(): void { if (!held && !motion.running && !lens.lifted && !liquid.item?.active) liquid.active = false; }

    indicator: null
    contentItem: null
    background: Rectangle {
        id: track
        readonly property real margin: height / 14
        readonly property real travel: width - lens.width - margin * 2
        readonly property color shade: Theme.mix(root.inactiveColor, root.paint, root.knob)
        radius: height / 2
        color: liquid.item ? "transparent" : shade
        border.width: Theme.increaseContrast ? 1 : 0
        border.color: Theme.controlBorder
        Behavior on color { enabled: !grip.dragged && !Theme.liquidGlass; SFade {} }

        FocusRing { shown: root.visualFocus }
        Loader {
            id: liquid
            active: false
            anchors.fill: parent
            sourceComponent: SLiquidTrack {
                kind: "switch"
                ground: root.inactiveColor
                inset: 0
                first: track.margin + lens.width / 2
                last: first + track.travel
                target: motion.position + lens.width / 2
                leadX: lens.height * 0.36
                leadY: leadX
                paints: [root.paint]
                onActiveChanged: if (!active) Qt.callLater(root.dry)
            }
        }
        SKnobMotion { // Under the finger exactly there
            id: motion
            length: lens.width
            travel: track.travel
            visible: root.visible
            target: track.margin + root.knob * track.travel
            grabbed: grip.dragged
            held: root.held // Its lens swells together with the real one
            onRunningChanged: if (!running) Qt.callLater(root.dry)
        }
        SLiquidKnob {
            id: lens
            y: track.margin
            width: height * aspect
            height: track.height - track.margin * 2
            targetX: motion.position
            held: root.enabled && (root.held || motion.flying)
            pull: rubber(grip.beyond)
            trackLength: track.width
            trackHeight: track.height
            pool: liquid.item
            fillColor: liquid.item ? root.paint : track.shade
            trackColor: liquid.item ? root.inactiveColor : track.shade
            onLiftedChanged: if (!lifted) Qt.callLater(root.dry)
        }
    }

    // Qt's own Switch sends clicked() after any drag, even one that ends where it began. Here a drag is decided by where
    // the knob is let go, and only a real flip clicks.
    MouseArea {
        id: grip
        property bool dragged: false
        property point start
        property real startKnob
        property real beyond: 0 // px, dragged past the end
        function rest(): void { dragged = false; beyond = 0; }
        anchors.fill: parent
        anchors.margins: -2 // At least 24 px high
        cursorShape: Qt.PointingHandCursor
        onPressed: event => {
            start = Qt.point(event.x, event.y);
            startKnob = root.checked ? 1 : 0;
            preventStealing = false;
            if (root.focusPolicy & Qt.ClickFocus) root.forceActiveFocus(Qt.MouseFocusReason);
        }
        onPositionChanged: event => {
            const dx = event.x - start.x, dy = event.y - start.y;
            if (!dragged) {
                if (Math.hypot(dx, dy) < 4) return;
                dragged = true;
                preventStealing = Math.abs(dx) > Math.abs(dy); // Otherwise the page may scroll, which cancels
            }
            const wanted = startKnob + dx / track.travel;
            root.knob = Math.max(0, Math.min(1, wanted));
            beyond = (wanted - root.knob) * track.travel;
        }
        onReleased: {
            const on = dragged ? root.knob > 0.5 : startKnob < 0.5;
            rest();
            if (on !== startKnob > 0.5 && on !== root.checked) root.click();
            root.go(root.checked ? 1 : 0);
        }
        onCanceled: { rest(); root.go(root.checked ? 1 : 0); }
    }
    SForbiddenArea {} // Last: SForbidden sees a MouseArea as working, its `enabled` does not know about the parent
}
