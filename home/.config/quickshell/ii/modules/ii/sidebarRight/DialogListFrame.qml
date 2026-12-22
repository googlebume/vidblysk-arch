import qs.modules.common
import QtQuick
import QtQuick.Layouts

/**
 * Holds the list of a dialog: edge to edge in Material, an inset grouped box in the Apple mode.
 */
Rectangle {
    Layout.fillHeight: true
    Layout.fillWidth: true
    Layout.topMargin: Appearance.apple ? 0 : -15
    Layout.bottomMargin: Appearance.apple ? 0 : -16
    Layout.leftMargin: Appearance.apple ? 0 : -Appearance.rounding.large
    Layout.rightMargin: Layout.leftMargin
    radius: Appearance.apple ? Appearance.rounding.small : 0
    color: Appearance.apple ? Appearance.colors.colFill : "transparent"
}
