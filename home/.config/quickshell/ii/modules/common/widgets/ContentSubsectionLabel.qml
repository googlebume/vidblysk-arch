import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

StyledText {
    text: "Subsection"
    color: Appearance.apple ? Appearance.colors.colOnLayer1 : Appearance.colors.colSubtext
    Layout.leftMargin: Appearance.apple ? 8 : 2
}
