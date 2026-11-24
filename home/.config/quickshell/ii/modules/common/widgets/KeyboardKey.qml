import QtQuick
import qs.kit
import qs.modules.common

/** A key cap in a text */
Rectangle {
    id: root
    property string key
    property real horizontalPadding: 6
    property real verticalPadding: 2
    property real borderWidth: 1
    property color borderColor: Theme.controlBorder
    property real borderRadius: Theme.radius.small
    property real pixelSize: Appearance.font.pixelSize.smaller
    property color keyColor: Theme.fill
    implicitWidth: Math.max(implicitHeight, label.implicitWidth + (horizontalPadding + borderWidth) * 2)
    implicitHeight: label.implicitHeight + (verticalPadding + borderWidth) * 2
    radius: Math.min(borderRadius, height / 2)
    color: keyColor
    border.width: borderWidth
    border.color: borderColor
    StyledText {
        id: label
        anchors.centerIn: parent
        font.family: Appearance.font.family.main
        font.pixelSize: root.pixelSize
        text: root.key
    }
}
