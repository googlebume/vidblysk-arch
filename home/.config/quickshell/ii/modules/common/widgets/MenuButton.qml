import qs.modules.common
import QtQuick

RippleButton {
    id: root

    // Apple mode: inset accent highlight
    readonly property bool accented: Appearance.apple && root.enabled && (root.hovered || root.appleDown || root.visualFocus)
    leftInset: Appearance.apple ? 5 : 0
    rightInset: leftInset
    buttonRadius: Appearance.apple ? Appearance.rounding.small - leftInset : 0
    colBackgroundHover: Appearance.apple ? Appearance.colors.colPrimaryGlass : Appearance.colors.colLayer1Hover
    colRipple: Appearance.apple ? Appearance.colors.colPrimaryGlass : Appearance.colors.colLayer1Active
    implicitHeight: Appearance.apple ? Appearance.sizes.controlHeight : 36
    implicitWidth: buttonTextWidget.implicitWidth + 14 * 2

    contentItem: StyledText {
        id: buttonTextWidget
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        text: root.buttonText
        horizontalAlignment: Text.AlignLeft
        font.pixelSize: Appearance.font.pixelSize.small
        color: root.accented ? Appearance.colors.colOnPrimary : (root.enabled || Appearance.apple) ? Appearance.m3colors.m3onSurface : Appearance.m3colors.m3outline

        Behavior on color {
            enabled: !Appearance.apple
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
    }

}
