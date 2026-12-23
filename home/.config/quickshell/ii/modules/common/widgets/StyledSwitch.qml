import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls

/**
 * Material 3 switch. See https://m3.material.io/components/switch/overview
 * In the Apple mode: Toggle(.switch) of macOS 26, with a capsule knob.
 */
Switch {
    id: root
    property real scale: 0.75 // Default in m3 spec is huge af
    implicitHeight: (Appearance.apple ? 28 : 32) * root.scale
    implicitWidth: (Appearance.apple ? 64 : 52) * root.scale
    // Turns on something real: a connection, a device, a service, protection. Green as at Apple, preferences keep the accent
    property bool service: false
    property color activeColor: Appearance.apple && root.service ? Appearance.colors.colSwitchOn : Appearance?.colors.colPrimary ?? "#685496"
    property color inactiveColor: Appearance.apple ? Appearance.colors.colFillActive : Appearance?.colors.colSurfaceContainerHighest ?? "#45464F"

    readonly property bool held: root.pressed || root.down || grip.pressed
    readonly property real appleKnobMargin: 2 * root.scale
    readonly property real appleKnobWidth: 39 * root.scale
    readonly property real appleKnobTravel: root.width - root.appleKnobWidth - root.appleKnobMargin * 2
    opacity: (Appearance.apple && !root.enabled && (root.parent?.enabled ?? true)) ? 0.4 : 1

    // Qt's own Switch sends clicked() after any drag, even one that ends where it began, and maps the pointer to the
    // indicator. Here a drag is decided by where the knob is let go, and only a real flip clicks.
    MouseArea {
        id: grip
        property bool startChecked
        property bool dragged
        property real startX
        property real startY
        property real knob // 0 is off, 1 is on
        property real beyond: 0 // px, dragged past the end
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: event => {
            startX = event.x;
            startY = event.y;
            startChecked = root.checked;
            knob = startChecked ? 1 : 0;
            dragged = preventStealing = false;
            beyond = 0;
            if (root.focusPolicy & Qt.ClickFocus) root.forceActiveFocus(Qt.MouseFocusReason);
        }
        onPositionChanged: event => {
            const dx = event.x - startX, dy = event.y - startY;
            if (!dragged && Math.hypot(dx, dy) > 4) {
                dragged = true;
                preventStealing = Math.abs(dx) > Math.abs(dy); // Otherwise the page may scroll, which cancels
            }
            const wanted = (startChecked ? 1 : 0) + dx / root.appleKnobTravel;
            if (!dragged) return;
            knob = Math.max(0, Math.min(1, wanted));
            beyond = (wanted - knob) * root.appleKnobTravel;
        }
        onReleased: {
            const on = dragged ? knob > 0.5 : !startChecked;
            if (on !== startChecked && on !== root.checked) root.click();
        }
    }

    // Custom track styling
    background: Rectangle {
        id: track
        width: parent.width
        height: parent.height
        radius: Appearance?.rounding.full ?? 9999
        // The color follows the knob while it is dragged through the liquid glass
        color: lens.flows && grip.pressed && grip.dragged ? ColorUtils.mix(root.activeColor, root.inactiveColor, grip.knob)
            : root.checked ? root.activeColor : root.inactiveColor
        border.width: !Appearance.apple ? 2 * root.scale : Appearance.appleOptions.increaseContrast ? 1 : 0
        border.color: root.checked ? root.activeColor : Appearance.m3colors.m3outline

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
        Behavior on border.color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        FocusRing {
            shown: root.visualFocus
            radius: root.height / 2
        }
    }

    LiquidKnob {
        id: lens
        z: 1
        visible: Appearance.apple
        width: root.appleKnobWidth
        height: root.height - root.appleKnobMargin * 2
        y: root.appleKnobMargin
        held: root.held && Appearance.apple
        follow: true
        // While dragged, stays under the pointer
        targetX: root.appleKnobMargin + (grip.pressed ? grip.knob : root.checked ? 1 : 0) * root.appleKnobTravel
        trackHeight: root.height
        trackLength: root.width
        overhang: 11 * root.scale
        pull: rubber(grip.beyond)
        fillColor: flows ? track.color : root.checked ? root.activeColor : root.inactiveColor
        growX: (flows ? 21 : 26) * root.scale
        growY: (flows ? 12 : 14) * root.scale
    }

    // Custom thumb styling
    indicator: Rectangle {
        visible: !Appearance.apple
        width: Appearance.apple ? root.appleKnobWidth : (root.pressed || root.down) ? (28 * root.scale) : root.checked ? (24 * root.scale) : (16 * root.scale)
        height: Appearance.apple ? root.height - root.appleKnobMargin * 2 : (root.pressed || root.down) ? (28 * root.scale) : root.checked ? (24 * root.scale) : (16 * root.scale)
        radius: Appearance.rounding.full
        color: Appearance.apple ? "#ffffff" : root.checked ? Appearance.m3colors.m3onPrimary : Appearance.m3colors.m3outline
        border.width: Appearance.apple ? 1 : 0
        border.color: Qt.rgba(0, 0, 0, 0.1)
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: Appearance.apple ? (root.checked ? root.width - root.appleKnobWidth - root.appleKnobMargin : root.appleKnobMargin)
            : root.checked ? ((root.pressed || root.down) ? (22 * root.scale) : 24 * root.scale) : ((root.pressed || root.down) ? (2 * root.scale) : 8 * root.scale)

        Behavior on anchors.leftMargin {
            NumberAnimation {
                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
            }
        }
        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
    }
}
