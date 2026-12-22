import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

TabButton {
    id: root
    property string buttonText
    property string buttonIcon
    property int rippleDuration: 1200
    property int tabContentWidth: buttonBackground.width - Math.min(buttonBackground.radius, buttonBackground.height / 2) * 2

    property color colBackground: ColorUtils.transparentize(Appearance.colors.colSurfaceContainer)
    property color colBackgroundHover: ColorUtils.transparentize(Appearance.colors.colOnSurface, root.checked ? 1 : Appearance.apple ? 0.92 : 0.95)
    property color colRipple: ColorUtils.transparentize(Appearance.colors.colOnSurface, Appearance.apple ? 0.86 : 0.95)

    PointingHandInteraction {}

    component RippleAnim: NumberAnimation {
        duration: rippleDuration
        easing.type: Appearance.animation.elementMoveEnter.type
        easing.bezierCurve: Appearance.animationCurves.standardDecel
    }

    MouseArea {
        id: tabMouseArea
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: (event) => {
            if (!Appearance.apple) root.click() // Because the MouseArea already consumed the event
            if (!rippleLoader.item) return;
            const {x,y} = event
            const stateY = buttonBackground.y;
            const dist = (ox,oy) => ox*ox + oy*oy
            const stateEndY = stateY + buttonBackground.height
            const radius = Math.sqrt(Math.max(dist(0, stateY), dist(0, stateEndY), dist(width, stateY), dist(width, stateEndY)))
            rippleLoader.item.start(x, y - stateY, radius);
        }
        onReleased: (event) => {
            rippleLoader.item?.fade();
            if (Appearance.apple && tabMouseArea.contains(Qt.point(event.x, event.y))) root.click(); // Dragged off: cancel
        }
    }

    background: Rectangle {
        id: buttonBackground
        anchors {
            fill: parent
            margins: Appearance.apple ? 5 : 3
        }
        radius: Appearance.apple ? height / 2 : Appearance?.rounding.normal
        implicitHeight: Appearance.apple ? Appearance.sizes.controlHeightLarge : 42
        color: ((Appearance.apple && tabMouseArea.containsPress) ? root.colRipple : root.hovered ? root.colBackgroundHover : root.colBackground)
        layer.enabled: !Appearance.apple
        layer.effect: OpacityMask {
            maskSource: Rectangle {
                width: buttonBackground.width
                height: buttonBackground.height
                radius: buttonBackground.radius
            }
        }
        
        Behavior on color {
            // Reading targetValue makes this update right before the write, so a press shows at once and eases out
            enabled: targetValue === undefined || !(Appearance.apple && tabMouseArea.containsPress)
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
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

                    property real implicitWidth: 0
                    property real implicitHeight: 0
                    visible: width > 0 && height > 0

                    Behavior on opacity {
                        animation: Appearance?.animation.elementMoveFast.colorAnimation.createObject(this)
                    }

                    RadialGradient {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: root.colRipple }
                            GradientStop { position: 0.3; color: root.colRipple }
                            GradientStop { position: 0.5 ; color: Qt.rgba(root.colRipple.r, root.colRipple.g, root.colRipple.b, 0) }
                        }
                    }

                    transform: Translate {
                        x: -ripple.width / 2
                        y: -ripple.height / 2
                    }
                }
            }
        }

        FocusRing {
            shown: root.visualFocus
        }
    }

    contentItem: Item {
        anchors.centerIn: buttonBackground
        RowLayout {
            anchors.centerIn: parent
            spacing: 0
            
            Loader {
                id: iconLoader
                active: buttonIcon?.length > 0
                sourceComponent: buttonIcon?.length > 0 ? materialSymbolComponent : null
                Layout.rightMargin: 5
            }

            Component {
                id: materialSymbolComponent
                MaterialSymbol {
                    verticalAlignment: Text.AlignVCenter
                    text: buttonIcon
                    iconSize: Appearance.apple ? Appearance.font.pixelSize.larger : Appearance.font.pixelSize.huge
                    fill: root.checked ? 1 : 0
                    color: root.checked ? (Appearance.apple ? Appearance.colors.colOnSurface : Appearance.colors.colPrimary) : Appearance.colors.colOnLayer1
                    Behavior on color {
                        animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                    }
                }
            }
            StyledText {
                id: buttonTextWidget
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Appearance.font.pixelSize.small
                color: root.checked ? (Appearance.apple ? Appearance.colors.colOnSurface : Appearance.colors.colPrimary) : Appearance.colors.colOnLayer1
                text: buttonText
                Behavior on color {
                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                }
            }
        }
    }
}