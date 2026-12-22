import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

ColumnLayout {
    id: root
    property string title
    property string icon: ""
    default property alias contentData: sectionContent.data

    Layout.fillWidth: true
    Layout.maximumWidth: Number.POSITIVE_INFINITY // Even with no visible rows
    spacing: Appearance.apple ? 8 : 6

    // Apple design: the rows sit in a rounded card with hairlines between them
    readonly property real cardPadding: 10
    readonly property list<real> rowTops: Appearance.apple ? collectRowTops(sectionContent, 0, -1).slice(1) : []

    // Items with a formContent (stacked ConfigRow, ContentSubsection) hold several rows
    function collectRowTops(layout: Item, offset: real, firstTop: real): list<real> {
        let tops = [];
        for (const child of layout.visibleChildren) {
            if (child.height <= 0) continue;
            const top = tops.length === 0 && firstTop >= 0 ? firstTop : offset + child.y;
            const content = child.formContent;
            if (content)
                tops = tops.concat(collectRowTops(content, offset + child.y + (content === child ? 0 : content.y), top));
            else
                tops.push(top);
        }
        return tops;
    }

    RowLayout {
        id: header
        Layout.leftMargin: Appearance.apple ? root.cardPadding : 0
        spacing: 6
        OptionalMaterialSymbol {
            icon: Appearance.apple ? "" : root.icon
            iconSize: Appearance.font.pixelSize.hugeass
        }
        StyledText {
            id: titleText
            text: root.title
            font.pixelSize: Appearance.apple ? Appearance.font.pixelSize.small : Appearance.font.pixelSize.larger
            font.weight: Appearance.apple ? Font.DemiBold : Font.Medium
            font.variableAxes: Appearance.apple ? Appearance.font.variableAxes.title : Appearance.font.variableAxes.main
            color: Appearance.colors.colOnSecondaryContainer

            Loader { // Lives here because a layout would try to arrange it. The header is painted before the rows.
                active: Appearance.apple
                x: -header.x - titleText.x
                y: sectionContent.y - root.cardPadding - header.y - titleText.y
                width: root.width
                height: sectionContent.height + root.cardPadding * 2
                sourceComponent: Rectangle {
                    color: Appearance.colors.colLayer1
                    radius: Appearance.rounding.normal
                    border.width: 1
                    border.color: Appearance.colors.colSeparator

                    Repeater {
                        model: root.rowTops.length
                        Rectangle {
                            required property int index
                            x: root.cardPadding + 8
                            y: root.cardPadding + (root.rowTops[index] ?? 0) - sectionContent.spacing / 2
                            width: parent.width - x * 2
                            height: 1
                            color: Appearance.colors.colSeparator
                        }
                    }
                }
            }
        }
    }

    ColumnLayout {
        id: sectionContent
        Layout.fillWidth: true
        Layout.margins: Appearance.apple ? root.cardPadding : 0
        spacing: Appearance.apple ? 14 : 4

    }
}
