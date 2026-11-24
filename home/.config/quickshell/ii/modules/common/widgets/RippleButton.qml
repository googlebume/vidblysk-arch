import QtQuick
import QtQuick.Controls
import qs.kit
import qs.modules.common
import qs.modules.common.functions

/** The plain button of the shell: any content over a plate that answers the pointer at once and swells like glass while pressed. */
Button {
    id: root
    property bool toggled
    property string buttonText
    property bool pointingHandCursor: true
    property real buttonRadius: Appearance.rounding.small
    property real buttonEffectiveRadius: buttonRadius
    readonly property Item plate: background // Its visible body, for SLiquid
    property bool liquid: true // Swells, stretches and lights up while pressed. Turn off for whole rows
    property var downAction // When left clicking (down)
    property var releaseAction // When left clicking (release)
    property var altAction // When right clicking
    property var middleClickAction // When middle clicking

    property color colBackground: ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1)
    property color colBackgroundHover: Appearance.colors.colLayer1Hover
    property color colBackgroundToggled: Appearance.colors.colPrimaryGlass
    property color colBackgroundToggledHover: Appearance.colors.colPrimaryGlassHover
    property color colRipple: Appearance.colors.colLayer1Active // While pressed
    property color colRippleToggled: Appearance.colors.colPrimaryGlassActive

    // The light of the press takes the color of what the button does, as in SControl: destructive, change, create, info
    property string intent: ""
    property color pressColor: Theme.intentColor(intent)
    readonly property bool tells: pressColor.a > 0
    readonly property real pressStrength: !tells ? 0 : Theme.dark ? Math.min(1, 0.27 / Math.max(0.05, Theme.luminance(pressColor))) : 1
    function pressFill(usual: color): color { return tells ? Qt.alpha(pressColor, (Theme.liquid ? 0.24 : 0.42) * (0.4 + 0.6 * pressStrength)) : usual; }

    // Goes away while the pointer is dragged off the button
    readonly property bool appleDown: pressed || (down && buttonMouseArea.containsMouse)
    property color buttonColor: toggled ? (appleDown ? colRippleToggled : hovered ? colBackgroundToggledHover : colBackgroundToggled)
        : appleDown ? pressFill(colRipple) : hovered ? colBackgroundHover : colBackground

    opacity: enabled ? 1 : Theme.disabledOpacity
    Keys.onReturnPressed: event => { if (!event.isAutoRepeat) click(); }
    Keys.onEnterPressed: event => { if (!event.isAutoRepeat) click(); }

    MouseArea {
        id: buttonMouseArea
        anchors.fill: parent
        cursorShape: root.pointingHandCursor ? Qt.PointingHandCursor : Qt.ArrowCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: event => {
            if (event.button === Qt.RightButton) return root.altAction?.(event);
            if (event.button === Qt.MiddleButton) return root.middleClickAction?.();
            root.down = true;
            if (root.liquid) Liquid.press(root, event.x, event.y);
            root.downAction?.();
        }
        onPositionChanged: event => Liquid.move(root, event.x, event.y)
        onReleased: event => {
            root.down = false;
            Liquid.release(root);
            if (event.button !== Qt.LeftButton) return;
            root.releaseAction?.();
            if (contains(Qt.point(event.x, event.y))) root.click(); // Dragged off: cancel
        }
        onCanceled: {
            root.down = false;
            Liquid.release(root);
        }
    }

    background: Rectangle {
        implicitHeight: 30
        radius: root.buttonEffectiveRadius
        color: root.buttonColor
        // Reading targetValue makes this update right before the write, so a press shows at once and eases out
        Behavior on color { enabled: targetValue === undefined || !root.appleDown; SFade {} }

        Loader {
            active: root.buttonColor.a > 0.02
            anchors.fill: parent
            sourceComponent: GlassRim {
                radius: root.buttonEffectiveRadius
                strength: root.toggled ? 0.55 : Theme.dark ? 0.3 : 0.45
            }
        }
        FocusRing {
            shown: root.visualFocus
            radius: root.buttonEffectiveRadius
            gap: root.clip ? -3 : 1
        }
    }
    contentItem: StyledText {
        text: root.buttonText
        color: root.toggled && root.enabled ? Appearance.colors.colOnPrimary : Appearance.m3colors.m3onBackground
    }
}
