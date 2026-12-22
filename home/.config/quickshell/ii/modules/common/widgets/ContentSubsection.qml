import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import qs.modules.common
import qs.modules.common.widgets

GridLayout {
    id: root
    property string title: ""
    property string tooltip: ""
    property string note: "" // Explanation under the row
    property color noteColor: Appearance.colors.colSubtext
    property real spacing: Appearance.apple ? 6 : 2
    readonly property Item formContent: sectionContent // See ContentSection
    default property alias contentData: sectionContent.data

    // Apple design: a single control goes to the right of its label if both fit, like LabeledContent of SwiftUI
    readonly property Item control: Appearance.apple && sectionContent.visibleChildren.length === 1 ? sectionContent.visibleChildren[0] : null
    readonly property real controlWidth: naturalWidth(control)
    readonly property bool sideBySide: controlWidth > 0 && header.implicitWidth + 16 + controlWidth <= width

    function naturalWidth(item: Item): real { // 0: always below the label
        let result = 0;
        if (item?.menu) { // ConfigSelectionArray with many options
            result = 260;
        } else if (item instanceof Flow) { // Its own implicitWidth depends on how it's wrapped now
            const cells = Array.from(item.children).filter(child => child.visible && child.implicitWidth > 0);
            result = cells.reduce((sum, cell) => sum + cell.implicitWidth, 0) + item.spacing * (cells.length - 1);
        } else if (item instanceof T.ComboBox) {
            result = 260;
        } else if (item instanceof T.TextArea || item instanceof T.TextField) {
            result = item.placeholderText ? 0 : 260; // With a placeholder it shows a label of its own
        }
        return result > 0 ? Math.ceil(result) + 1 + item.Layout.leftMargin + item.Layout.rightMargin : 0;
    }

    Layout.fillWidth: true
    Layout.topMargin: Appearance.apple ? 0 : 4
    columns: sideBySide ? 2 : 1
    rowSpacing: spacing
    columnSpacing: 0

    RowLayout {
        id: header
        ContentSubsectionLabel {
            visible: root.title && root.title.length > 0
            text: root.title
        }
        MaterialSymbol {
            visible: root.tooltip && root.tooltip.length > 0
            text: "info"
            iconSize: Appearance.font.pixelSize.large
            
            color: Appearance.colors.colSubtext
            MouseArea {
                id: infoMouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.WhatsThisCursor
                StyledToolTip {
                    extraVisibleCondition: false
                    alternativeVisibleCondition: infoMouseArea.containsMouse
                    text: root.tooltip
                }
            }
        }
        Item { Layout.fillWidth: true }
    }
    ColumnLayout {
        id: sectionContent
        Layout.fillWidth: !root.sideBySide
        Layout.preferredWidth: root.sideBySide ? root.controlWidth : -1
        spacing: Appearance.apple ? 14 : 2
    }
    Loader {
        active: root.note.length > 0
        visible: active
        Layout.columnSpan: root.columns
        Layout.fillWidth: true
        Layout.leftMargin: Appearance.apple ? 8 : 2
        Layout.rightMargin: 8
        Layout.topMargin: Appearance.apple ? 0 : 4
        sourceComponent: StyledText {
            wrapMode: Text.WordWrap
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: root.noteColor
            text: root.note
        }
    }
}
