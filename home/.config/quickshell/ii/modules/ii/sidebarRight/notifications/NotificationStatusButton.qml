import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

GroupButton {
    id: button
    property string buttonIcon: ""
    property string buttonText: ""

    baseHeight: Appearance.apple ? Appearance.sizes.controlHeightLarge : 36
    baseWidth: (Appearance.apple && buttonText === "") ? baseHeight : content.implicitWidth + 46
    clickedWidth: baseWidth + 6
    bounce: !Appearance.apple

    buttonRadius: baseHeight / 2
    buttonRadiusPressed: Appearance.apple ? buttonRadius : Appearance.rounding.small
    // Apple: icons are round bordered buttons, the count is a plain label
    colBackground: Appearance.apple ? (buttonIcon !== "" ? Appearance.colors.colLayer1 : "transparent") : Appearance.colors.colLayer2
    colBackgroundHover: Appearance.apple ? Appearance.colors.colFillHover : Appearance.colors.colLayer2Hover
    colBackgroundActive: Appearance.apple ? Appearance.colors.colFillActive : Appearance.colors.colLayer2Active
    property color colText: toggled ? Appearance.m3colors.m3onPrimary : (Appearance.apple && buttonIcon === "") ? Appearance.colors.colSubtext : Appearance.colors.colOnLayer1

    contentItem: Item {
        id: content
        anchors.fill: parent
        implicitWidth: contentRowLayout.implicitWidth
        implicitHeight: contentRowLayout.implicitHeight
        RowLayout {
            id: contentRowLayout
            anchors.centerIn: parent
            spacing: 5
            MaterialSymbol {
                visible: buttonIcon !== ""
                text: buttonIcon
                iconSize: Appearance.apple ? 20 : Appearance.font.pixelSize.huge
                color: button.colText
            }
            StyledText {
                visible: buttonText !== ""
                text: buttonText
                font.pixelSize: Appearance.apple ? Appearance.font.pixelSize.smallie : Appearance.font.pixelSize.small
                color: button.colText
            }
        }
    }

}