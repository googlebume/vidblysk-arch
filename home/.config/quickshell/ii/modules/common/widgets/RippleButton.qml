import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls

/**
 * A button with ripple effect similar to in Material Design.
 */
Button {
    id: root
    property bool toggled
    property string buttonText
    property bool pointingHandCursor: true
    property real buttonRadius: Appearance?.rounding?.small ?? 4
    property real buttonRadiusPressed: buttonRadius
    property real buttonEffectiveRadius: (root.down && !Appearance.apple) ? root.buttonRadiusPressed : root.buttonRadius
    property int rippleDuration: 1200
    property bool rippleEnabled: true
    property bool liquid: true // Apple mode: swells, stretches and lights up while pressed. Turn off for whole rows
    property var downAction // When left clicking (down)
    property var releaseAction // When left clicking (release)
    property var altAction // When right clicking
    property var middleClickAction // When middle clicking

    property color colBackground: ColorUtils.transparentize(Appearance?.colors.colLayer1Hover, 1) || "transparent"
    property color colBackgroundHover: Appearance?.colors.colLayer1Hover ?? "#E5DFED"
    property color colBackgroundToggled: Appearance?.colors.colPrimaryGlass ?? "#65558F"
    property color colBackgroundToggledHover: Appearance?.colors.colPrimaryGlassHover ?? "#77699C"
    property color colRipple: Appearance?.colors.colLayer1Active ?? "#D6CEE2"
    property color colRippleToggled: Appearance?.colors.colPrimaryGlassActive ?? "#D6CEE2"

    // Pressed look of the Apple mode. Goes away while the pointer is dragged off the button.
    readonly property bool appleDown: Appearance.apple && (root.pressed || (root.down && buttonMouseArea.containsMouse))

    opacity: root.enabled ? 1 : 0.4
    property color buttonColor: ColorUtils.transparentize(root.toggled ? 
        (root.appleDown ? colRippleToggled : root.hovered ? colBackgroundToggledHover : 
            colBackgroundToggled) :
        (root.appleDown ? colRipple : root.hovered ? colBackgroundHover : 
            colBackground), (root.enabled || Appearance.apple) ? 0 : 1)
    property color rippleColor: root.toggled ? colRippleToggled : colRipple

    function startRipple(x, y) {
        if (!rippleLoader?.item) return;
        const stateY = buttonBackground.y;

        const dist = (ox,oy) => ox*ox + oy*oy
        const stateEndY = stateY + buttonBackground.height
        const radius = Math.sqrt(Math.max(dist(0, stateY), dist(0, stateEndY), dist(width, stateY), dist(width, stateEndY)))
        rippleLoader.item.start(x, y - stateY, radius);
    }

    component RippleAnim: NumberAnimation {
        duration: rippleDuration
        easing.type: Appearance?.animation.elementMoveEnter.type
        easing.bezierCurve: Appearance?.animationCurves.standardDecel
    }

    MouseArea {
        id: buttonMouseArea
        anchors.fill: parent
        cursorShape: root.pointingHandCursor ? Qt.PointingHandCursor : Qt.ArrowCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: (event) => { 
            if(event.button === Qt.RightButton) {
                if (root.altAction) root.altAction(event);
                return;
            }
            if(event.button === Qt.MiddleButton) {
                if (root.middleClickAction) root.middleClickAction();
                return;
            }
            root.down = true
            if (root.liquid) Liquid.press(root, event.x, event.y);
            if (root.downAction) root.downAction();
            if (!root.rippleEnabled) return;
            const {x,y} = event
            startRipple(x, y)
        }
        onPositionChanged: (event) => Liquid.move(root, event.x, event.y)
        onReleased: (event) => {
            root.down = false
            Liquid.release(root);
            if (event.button != Qt.LeftButton) return;
            if (root.releaseAction) root.releaseAction();
            if (Appearance.apple && !buttonMouseArea.contains(Qt.point(event.x, event.y))) return; // Dragged off: cancel
            root.click() // Because the MouseArea already consumed the event
            if (!root.rippleEnabled) return;
            rippleLoader?.item?.fade();
        }
        onCanceled: (event) => {
            root.down = false
            Liquid.release(root);
            if (!root.rippleEnabled) return;
            rippleLoader?.item?.fade();
        }
    }

    background: Rectangle {
        id: buttonBackground
        radius: root.buttonEffectiveRadius
        implicitHeight: 30

        color: root.buttonColor
        Behavior on color {
            // Reading targetValue makes this update right before the write, so a press shows at once and eases out
            enabled: targetValue === undefined || !root.appleDown
            animation: Appearance?.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        layer.enabled: !Appearance.apple
        layer.effect: OpacityMask {
            maskSource: Rectangle {
                width: buttonBackground.width
                height: buttonBackground.height
                radius: root.buttonEffectiveRadius
            }
        }

        Loader {
            id: rippleLoader
            active: !Appearance.apple
            sourceComponent: Item {
                function start(x, y, radius) {
                    rippleAnim.x = x;
                    rippleAnim.y = y;
                    rippleAnim.radius = radius;
                    rippleFadeAnim.complete();
                    rippleAnim.restart();
                }
                function fade() {
                    rippleFadeAnim.restart();
                }

                RippleAnim {
                    id: rippleFadeAnim
                    duration: rippleDuration * 2
                    target: ripple
                    property: "opacity"
                    to: 0
                }

                SequentialAnimation {
                    id: rippleAnim

                    property real x
                    property real y
                    property real radius

                    PropertyAction {
                        target: ripple
                        property: "x"
                        value: rippleAnim.x
                    }
                    PropertyAction {
                        target: ripple
                        property: "y"
                        value: rippleAnim.y
                    }
                    PropertyAction {
                        target: ripple
                        property: "opacity"
                        value: 1
                    }
                    ParallelAnimation {
                        RippleAnim {
                            target: ripple
                            properties: "implicitWidth,implicitHeight"
                            from: 0
                            to: rippleAnim.radius * 2
                        }
                    }
                }

                Item {
                    id: ripple
                    width: ripple.implicitWidth
                    height: ripple.implicitHeight
                    opacity: 0
                    visible: width > 0 && height > 0

                    property real implicitWidth: 0
                    property real implicitHeight: 0

                    Behavior on opacity {
                        animation: Appearance?.animation.elementMoveFast.colorAnimation.createObject(this)
                    }

                    RadialGradient {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: root.rippleColor }
                            GradientStop { position: 0.3; color: root.rippleColor }
                            GradientStop { position: 0.5; color: Qt.rgba(root.rippleColor.r, root.rippleColor.g, root.rippleColor.b, 0) }
                        }
                    }

                    transform: Translate {
                        x: -ripple.width / 2
                        y: -ripple.height / 2
                    }
                }
            }
        }

        Loader {
            active: Appearance.apple && root.buttonColor.a > 0.02
            anchors.fill: parent
            sourceComponent: GlassRim {
                radius: root.buttonEffectiveRadius
                strength: root.toggled ? 0.55 : Appearance.m3colors.darkmode ? 0.3 : 0.45
            }
        }
        FocusRing {
            shown: root.visualFocus
            radius: root.buttonEffectiveRadius
            anchors.margins: root.clip ? 0 : -3
        }
    }

    contentItem: StyledText {
        text: root.buttonText
    }
}
