import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    required property string text
    property bool shown: false
    property real horizontalPadding: Appearance.apple ? 8 : 10
    property real verticalPadding: Appearance.apple ? 4 : 5
    property alias font: tooltipTextObject.font
    implicitWidth: tooltipTextObject.width + 2 * root.horizontalPadding
    implicitHeight: tooltipTextObject.implicitHeight + 2 * root.verticalPadding

    property bool isVisible: Appearance.apple ? backgroundRectangle.opacity > 0 : backgroundRectangle.implicitHeight > 0

    Rectangle {
        id: backgroundRectangle
        anchors {
            bottom: root.bottom
            horizontalCenter: root.horizontalCenter
        }
        color: Appearance?.colors.colTooltip ?? "#3C4043"
        radius: Appearance?.rounding.verysmall ?? 7
        border.width: Appearance.apple ? 1 : 0
        border.color: Appearance.colors.colLayer0Border
        opacity: shown ? 1 : 0
        implicitWidth: (shown || Appearance.apple) ? (tooltipTextObject.width + 2 * root.horizontalPadding) : 0
        implicitHeight: (shown || Appearance.apple) ? (tooltipTextObject.implicitHeight + 2 * root.verticalPadding) : 0
        clip: true

        Behavior on implicitWidth {
            enabled: !Appearance.apple
            animation: Appearance?.animation.elementMoveFast.numberAnimation.createObject(this)
        }
        Behavior on implicitHeight {
            enabled: !Appearance.apple
            animation: Appearance?.animation.elementMoveFast.numberAnimation.createObject(this)
        }
        Behavior on opacity {
            animation: Appearance?.animation.elementMoveFast.numberAnimation.createObject(this)
        }

        StyledText {
            id: tooltipTextObject
            anchors.centerIn: parent
            width: Appearance.apple ? Math.min(implicitWidth, 320) : implicitWidth
            text: root.text
            font.pixelSize: Appearance?.font.pixelSize.smaller ?? 14
            font.hintingPreference: Font.PreferNoHinting // Prevent shaky text
            color: Appearance?.colors.colOnTooltip ?? "#FFFFFF"
            wrapMode: Text.Wrap
        }
    }   
}

