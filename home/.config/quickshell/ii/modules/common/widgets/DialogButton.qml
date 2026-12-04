import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick

/**
 * Material 3 dialog button. See https://m3.material.io/components/dialogs/overview
 * In the Apple mode it's .bordered, or .borderedProminent if marked as `primary`.
 */
RippleButton {
    id: root

    property string buttonText
    property bool primary: false // The likely choice. Only shows in the Apple mode
    readonly property bool prominent: primary && enabled // Accent only when it can be pressed
    padding: 14
    implicitHeight: Appearance.apple ? Appearance.sizes.controlHeight : 36
    implicitWidth: buttonTextWidget.implicitWidth + padding * 2
    buttonRadius: Appearance?.rounding.full ?? 9999

    property color colEnabled: Appearance.apple ? (prominent ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer3) : Appearance?.colors.colPrimary ?? "#65558F"
    property color colDisabled: Appearance.apple ? colEnabled : Appearance?.m3colors.m3outline ?? "#8D8C96"
    colBackground: Appearance.apple ? (prominent ? Appearance.colors.colPrimaryGlass : Appearance.colors.colFill) : ColorUtils.transparentize(Appearance.colors.colLayer3)
    colBackgroundHover: Appearance.apple ? (prominent ? Appearance.colors.colPrimaryGlassHover : Appearance.colors.colFillHover) : Appearance.colors.colLayer3Hover
    colRipple: Appearance.apple ? (prominent ? Appearance.colors.colPrimaryGlassActive : Appearance.colors.colFillActive) : Appearance.colors.colLayer3Active
    property alias colText: buttonTextWidget.color

    contentItem: StyledText {
        id: buttonTextWidget
        anchors.fill: parent
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        text: buttonText
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: Appearance?.font.pixelSize.small ?? 12
        color: root.enabled ? root.colEnabled : root.colDisabled

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
    }

}
