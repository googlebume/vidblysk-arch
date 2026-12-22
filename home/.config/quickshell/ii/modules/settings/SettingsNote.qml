import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Explanation under a setting
 */
StyledText {
    Layout.fillWidth: true
    Layout.leftMargin: Appearance.apple ? 8 : 2
    Layout.rightMargin: 8
    visible: text.length > 0
    wrapMode: Text.WordWrap
    font.pixelSize: Appearance.font.pixelSize.smaller
    color: Appearance.colors.colSubtext
}
