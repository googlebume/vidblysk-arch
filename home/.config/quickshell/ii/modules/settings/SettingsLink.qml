import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

/**
 * Row that leads to another page (`page`, `target`: label of the row to show there) or does something else on click.
 */
SControl {
    id: root
    property string icon
    property string note
    property string page
    property string target
    property bool symbolShown: true // Its place stays
    property string symbol: page ? "chevron_right" : "open_in_new"
    Layout.fillWidth: true
    implicitHeight: Math.max(row.implicitHeight + 4, Appearance.sizes.controlHeight)
    liquid: false
    onClicked: if (page) SettingsNav.open(page, target, "")

    SettingsRowPlate {
        owner: root
        first: root.y <= 0
        last: root.y + root.height >= (root.parent?.height ?? 0) - 0.5
    }
    SFocusRing { shown: root.focusVisible; targetRadius: Theme.radius.small }
    RowLayout {
        id: row
        anchors.fill: parent
        spacing: 10
        OptionalMaterialSymbol {
            Layout.leftMargin: 8
            icon: root.icon
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: root.icon ? 0 : 8
            spacing: 0
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: root.label
                color: Appearance.colors.colOnSecondaryContainer
            }
            SettingsNote {
                Layout.leftMargin: 0
                text: root.note
            }
        }
        MaterialSymbol {
            Layout.rightMargin: 8
            text: root.symbol
            opacity: root.symbolShown ? 1 : 0
            iconSize: Appearance.font.pixelSize.larger
            color: Theme.label2
        }
    }
}
