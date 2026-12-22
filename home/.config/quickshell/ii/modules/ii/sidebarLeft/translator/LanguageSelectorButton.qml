import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts

RippleButton {
    id: root
    property string displayText: ""
    colBackground: Appearance.apple ? Appearance.colors.colFill : Appearance.colors.colLayer2
    colBackgroundHover: Appearance.apple ? Appearance.colors.colFillHover : Appearance.colors.colLayer1Hover
    colRipple: Appearance.apple ? Appearance.colors.colFillActive : Appearance.colors.colLayer1Active
    buttonRadius: Appearance.apple ? height / 2 : Appearance.rounding.small

    implicitWidth: contentItem.implicitWidth + horizontalPadding * 2
    implicitHeight: Appearance.apple ? Appearance.sizes.controlHeight : contentItem.implicitHeight + verticalPadding * 2

    contentItem: Item {
        anchors.centerIn: parent
        implicitWidth: languageRow.implicitWidth
        implicitHeight: languageText.implicitHeight
        RowLayout {
            id: languageRow
            anchors.centerIn: parent
            spacing: 0
            StyledText {
                id: languageText
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: 5
                text: root.displayText
                color: Appearance.colors.colOnLayer2
                font.pixelSize: Appearance.font.pixelSize.small
            }
            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                iconSize: Appearance.apple ? 16 : Appearance.font.pixelSize.hugeass
                text: Appearance.apple ? "unfold_more" : "arrow_drop_down"
                color: Appearance.colors.colOnLayer2
            }
        }
    }
}
