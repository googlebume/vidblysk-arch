import qs.modules.common
import qs.kit
import qs.modules.common.widgets
import QtQuick

Item {
    id: root

    implicitWidth: quoteBox.implicitWidth
    implicitHeight: quoteBox.implicitHeight

    StyledDropShadow {
        target: quoteBox
        shadowVerticalOffset: 2
        shadowColor: Appearance.colors.colShadow
        blurMax: 12
    }
    
    Rectangle {
        id: quoteBox
        visible: false // The shadow already draws it

        implicitWidth: quoteRow.implicitWidth + 8 * 2
        implicitHeight: quoteRow.implicitHeight + 4 * 2
        radius: Theme.radius.control
        color: Appearance.colors.colSecondaryContainer

        Row {
            id: quoteRow
            anchors.centerIn: parent
            spacing: 4
            
            MaterialSymbol {
                id: quoteIcon
                anchors.top: parent.top
                iconSize: Appearance.font.pixelSize.huge
                text: "format_quote"
                color: Appearance.colors.colOnSecondaryContainer
            }
            StyledText {
                id: quoteStyledText
                horizontalAlignment: Text.AlignLeft
                text: Config.options.background.widgets.clock.quote.text
                color: Appearance.colors.colOnSecondaryContainer
                font {
                    family: Appearance.font.family.reading
                    pixelSize: Appearance.font.pixelSize.large
                    weight: Font.Normal
                }
            }
        }
    }
}
