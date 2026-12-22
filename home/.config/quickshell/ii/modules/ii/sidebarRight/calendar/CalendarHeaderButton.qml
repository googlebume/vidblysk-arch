import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick

RippleButton {
    id: button
    property string buttonText: ""
    property string tooltipText: ""
    property bool forceCircle: false

    implicitHeight: Appearance.apple ? Appearance.sizes.controlHeight : 30
    implicitWidth: forceCircle ? implicitHeight : (contentItem.implicitWidth + 10 * 2)
    Behavior on implicitWidth {
        SmoothedAnimation {
            velocity: Appearance.animation.elementMove.velocity
        }
    }

    background.anchors.fill: button
    buttonRadius: Appearance.rounding.full
    colBackground: Appearance.apple ? ColorUtils.transparentize(Appearance.colors.colFillHover, 1) : Appearance.colors.colLayer2
    colBackgroundHover: Appearance.apple ? Appearance.colors.colFillHover : Appearance.colors.colLayer2Hover
    colRipple: Appearance.apple ? Appearance.colors.colFillActive : Appearance.colors.colLayer2Active

    contentItem: StyledText {
        text: buttonText
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: Appearance.apple ? Appearance.font.pixelSize.normal : Appearance.font.pixelSize.larger
        font.variableAxes: Appearance.apple ? Appearance.font.variableAxes.title : Appearance.font.variableAxes.main
        color: Appearance.colors.colOnLayer1
    }

    StyledToolTip {
        text: tooltipText
        extraVisibleCondition: tooltipText.length > 0
    }
}