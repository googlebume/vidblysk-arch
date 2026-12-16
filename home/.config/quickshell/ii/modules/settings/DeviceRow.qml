import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Row of a network, device or VPN: icon, name, status and buttons at the end. More content can go below.
 */
ColumnLayout {
    id: root
    property string icon
    property bool active: false
    property string name
    property string status
    property bool error: false
    default property alias buttons: buttonRow.data
    property alias below: belowColumn.data
    Layout.fillWidth: true
    Layout.leftMargin: 8
    Layout.rightMargin: 8
    spacing: 0

    RowLayout {
        spacing: 10
        Rectangle {
            implicitWidth: 28
            implicitHeight: 28
            radius: 14
            color: root.active ? Appearance.colors.colPrimaryGlass : Appearance.colors.colSecondaryContainer
            MaterialSymbol {
                anchors.centerIn: parent
                text: root.icon
                fill: 1
                iconSize: 17
                color: root.active ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSecondaryContainer
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: root.name
                color: Appearance.colors.colOnLayer1
            }
            StyledText {
                Layout.fillWidth: true
                visible: text.length > 0
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                font.pixelSize: Appearance.font.pixelSize.smaller
                text: root.status
                color: root.error ? Appearance.colors.colError : Appearance.colors.colSubtext
            }
        }
        RowLayout {
            id: buttonRow
            spacing: 6
        }
    }
    ColumnLayout {
        id: belowColumn
        // Not hidden while empty: children of a hidden item never count as visible, so it would stay hidden
        Layout.topMargin: implicitHeight > 0 ? 8 : 0
        Layout.fillWidth: true
        Layout.leftMargin: 38
        spacing: 8
    }
}
