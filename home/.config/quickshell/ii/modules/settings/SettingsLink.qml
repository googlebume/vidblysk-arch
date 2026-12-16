import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Row that leads to another page (`page`, `target`: label of the row to show there) or does something else on click.
 */
Item {
    id: root
    property string icon
    property string label
    property string note
    property string page
    property string target
    property string symbol: page ? "chevron_right" : "open_in_new"
    signal clicked()
    Layout.fillWidth: true
    implicitHeight: button.implicitHeight

    RippleButton { // Not the root: a button already has an `icon` of another type
        id: button
        anchors.fill: parent
        liquid: false
        padding: 0
        implicitHeight: Math.max(row.implicitHeight + 4, Appearance.sizes.controlHeight)
        buttonRadius: Appearance.rounding.verysmall
        Accessible.name: root.label
        onClicked: {
            if (root.page) SettingsNav.open(root.page, root.target, "");
            root.clicked();
        }

        contentItem: RowLayout {
            id: row
            spacing: 10
            opacity: root.enabled ? 1 : 0.4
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
                iconSize: Appearance.font.pixelSize.larger
                color: Appearance.colors.colSubtext
            }
        }
    }
}
