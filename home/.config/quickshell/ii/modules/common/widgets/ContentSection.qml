import qs.kit
import QtQuick
import QtQuick.Layouts
import qs.modules.common

/** Section(title) of a grouped form */
ColumnLayout {
    id: root
    property bool shown: true // Opens and closes smoothly, unlike `visible`
    readonly property Reveal reveal: Reveal { row: root; shown: root.shown }
    property string title
    property string icon // Not shown, a header is only a text
    default property alias contentData: sectionContent.data

    Layout.fillWidth: true
    Layout.maximumWidth: Number.POSITIVE_INFINITY // Even with no visible rows
    spacing: 8

    // The rows sit in a rounded card with hairlines between them
    readonly property real cardPadding: 10
    readonly property list<point> rowTops: collectRowTops(sectionContent, 0, null).slice(1) // Where the gap above starts, opacity of the line in it

    // Items with a formContent (ContentSubsection) hold several rows
    function collectRowTops(layout: Item, offset: real, firstTop: var): list<point> {
        let tops = [];
        for (const child of layout.visibleChildren) {
            if (child.height <= 0) continue;
            const top = tops.length === 0 && firstTop ? firstTop : Qt.point(offset + child.y - child.Layout.topMargin, Math.min(1, child.height / 20));
            const content = child.formContent;
            if (content)
                tops = tops.concat(collectRowTops(content, offset + child.y + (content === child ? 0 : content.y), top));
            else
                tops.push(top);
        }
        return tops;
    }

    StyledText {
        id: header
        Layout.leftMargin: root.cardPadding
        text: root.title
        font.pixelSize: Appearance.font.pixelSize.small
        font.weight: Font.DemiBold
        font.variableAxes: Appearance.font.variableAxes.title
        color: Appearance.colors.colOnSecondaryContainer
        Accessible.role: Accessible.Heading

        Rectangle { // The card. Lives here because a layout would try to arrange it. The header is painted before the rows.
            x: -header.x
            y: sectionContent.y - root.cardPadding - header.y
            width: root.width
            height: sectionContent.height + root.cardPadding * 2
            radius: Theme.radius.card
            color: Appearance.colors.colLayer1
            border.width: 1
            border.color: Theme.separator

            Repeater {
                model: root.rowTops.length
                Rectangle {
                    required property int index
                    x: root.cardPadding + 8
                    y: root.cardPadding + (root.rowTops[index]?.x ?? 0) + sectionContent.gap / 2
                    opacity: root.rowTops[index]?.y ?? 0
                    width: (parent?.width ?? 0) - x * 2 // No parent for a moment while the page goes away
                    height: 1
                    color: Theme.separator
                }
            }
        }
    }

    RevealColumn {
        id: sectionContent
        Layout.fillWidth: true
        Layout.margins: root.cardPadding
        gap: 14
    }
}
