import qs.modules.common
import qs.modules.common.functions
import QtQuick
import QtQuick.Shapes
import Qt5Compat.GraphicalEffects

Item {
    id: root

    property int implicitSize: 18
    property int lineWidth: 2
    property real value: 0
    property color colPrimary: Appearance?.colors.colOnSecondaryContainer ?? "#685496"
    property color colSecondary: ColorUtils.transparentize(colPrimary, Appearance.apple ? 0.75 : 0.5) ?? "#F1D3F9"
    property real gapAngle: 360 / 18
    property bool fill: true
    property int fillOverflow: 2
    property bool enableAnimation: true
    property int animationDuration: Appearance.duration(800)
    property var easingType: Easing.OutCubic
    property bool accountForLightBleeding: true
    default property Item textMask: Item {
        width: implicitSize
        height: implicitSize
        StyledText {
            anchors.centerIn: parent
            text: Math.round(root.value * 100)
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }

    implicitWidth: implicitSize
    implicitHeight: implicitSize

    property real degree: value * 360
    property real centerX: root.width / 2
    property real centerY: root.height / 2
    property real arcRadius: root.implicitSize / 2 - root.lineWidth / 2 - (0.5 * root.accountForLightBleeding)
    property real startAngle: -90

    Behavior on degree {
        enabled: root.enableAnimation
        NumberAnimation {
            duration: root.animationDuration
            easing.type: root.easingType
        }

    }

    Loader {
        id: maskedLoader
        active: !Appearance.apple
        anchors.fill: parent
        sourceComponent: Item {
            Rectangle {
                id: contentItem
                anchors.fill: parent
                radius: implicitSize / 2
                color: root.colSecondary
                visible: false
                layer.enabled: true
                layer.smooth: true

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        id: primaryPath
                        pathHints: ShapePath.PathSolid & ShapePath.PathNonIntersecting
                        strokeColor: root.colPrimary
                        strokeWidth: root.lineWidth
                        capStyle: ShapePath.RoundCap
                        fillColor: root.colPrimary

                        startX: root.centerX
                        startY: root.centerY

                        PathAngleArc {
                            moveToStart: false
                            centerX: root.centerX
                            centerY: root.centerY
                            radiusX: root.arcRadius
                            radiusY: root.arcRadius
                            startAngle: root.startAngle
                            sweepAngle: root.degree
                        }
                        PathLine {
                            x: primaryPath.startX
                            y: primaryPath.startY
                        }
                    }
                }
            }

            OpacityMask {
                anchors.fill: parent
                source: contentItem
                invert: true
                maskSource: root.textMask
            }
        }
    }

    // Apple mode: a plain ring with the mask item as a regular icon inside. Needs no offscreen textures.
    Loader {
        active: Appearance.apple
        anchors.fill: parent
        sourceComponent: Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: root.colSecondary
                strokeWidth: root.lineWidth
                fillColor: "transparent"
                PathAngleArc {
                    centerX: root.centerX
                    centerY: root.centerY
                    radiusX: root.arcRadius
                    radiusY: root.arcRadius
                    sweepAngle: 360
                }
            }
            ShapePath {
                strokeColor: root.colPrimary
                strokeWidth: root.lineWidth
                capStyle: ShapePath.RoundCap
                fillColor: "transparent"
                PathAngleArc {
                    centerX: root.centerX
                    centerY: root.centerY
                    radiusX: root.arcRadius
                    radiusY: root.arcRadius
                    startAngle: root.startAngle
                    sweepAngle: root.degree
                }
            }
        }
    }
    Item {
        id: iconHolder
        anchors.fill: parent
    }
    Binding {
        target: root.textMask
        property: "parent"
        value: iconHolder
        when: Appearance.apple && maskedLoader.status === Loader.Null // Moving it while still used as a mask makes it vanish
    }
}
