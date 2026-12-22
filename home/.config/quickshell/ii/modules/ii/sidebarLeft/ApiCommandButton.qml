import qs.modules.common
import qs.modules.common.widgets
import QtQuick

GroupButton {
    id: button
    property string buttonText

    horizontalPadding: Appearance.apple ? 10 : 8
    verticalPadding: Appearance.apple ? 4 : 6

    baseWidth: contentItem.implicitWidth + horizontalPadding * 2
    clickedWidth: baseWidth + 14
    baseHeight: contentItem.implicitHeight + verticalPadding * 2
    bounce: !Appearance.apple
    buttonRadius: (down && !Appearance.apple) ? Appearance.rounding.verysmall : Appearance.apple ? height / 2 : Appearance.rounding.small

    colBackground: Appearance.apple ? Appearance.colors.colFill : Appearance.colors.colLayer2
    colBackgroundHover: Appearance.apple ? Appearance.colors.colFillHover : Appearance.colors.colLayer2Hover
    colBackgroundActive: Appearance.apple ? Appearance.colors.colFillActive : Appearance.colors.colLayer2Active

    contentItem: StyledText {
        horizontalAlignment: Text.AlignHCenter
        text: buttonText
        font.pixelSize: Appearance.apple ? Appearance.font.pixelSize.smallie : Appearance.font.pixelSize.small
        color: Appearance.m3colors.m3onSurface
    }
}