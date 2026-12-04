import QtQuick
import qs.modules.common
import qs.modules.common.functions

Item {
    id: root
    z: 99
    required property Item target
    property real fadeSize: Appearance.apple ? 16 : Appearance.m3colors.darkmode ? 40 : 20
    property color color: Appearance.colors.colLayer1Base
    // Surfaces are glass in the Apple mode, a solid edge would look like a stripe
    readonly property color edgeColor: Appearance.apple ? ColorUtils.transparentize(root.color, root.transparency) : root.color
    property real transparency: Appearance.backgroundTransparency // Of the surface under it, see Appearance.glass
    property bool vertical: true

    anchors.fill: target

    EndGradient {
        anchors {
            top: parent.top
            left: parent.left
            right: vertical ? parent.right : undefined
            bottom: vertical ? undefined : parent.bottom
        }
        shown: !(root.vertical ? root.target.atYBeginning : root.target.atXBeginning)
    }

    EndGradient {
        anchors {
            bottom: parent.bottom
            right: parent.right
            left: vertical ? parent.left : undefined
            top: vertical ? undefined : parent.top
        }
        shown: !(root.vertical ? root.target.atYEnd : root.target.atXEnd)
        rotation: 180
    }

    component EndGradient: Rectangle {
        required property bool shown
        height: vertical ? root.fadeSize : parent.height
        width: vertical ? parent.width : root.fadeSize

        opacity: shown ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            animation: Appearance?.animation.elementMoveFast.numberAnimation.createObject(this)
        }

        gradient: Gradient {
            orientation: root.vertical ? Gradient.Vertical : Gradient.Horizontal
            GradientStop {
                position: 0.0
                color: root.edgeColor
            }
            GradientStop {
                position: 1.0
                color: ColorUtils.transparentize(root.edgeColor)
            }
        }
    }
}
