import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.services
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Services.Pipewire

RadioButton {
    id: root
    padding: 4
    implicitHeight: contentItem.implicitHeight + padding * 2
    property string description
    property color activeColor: Appearance?.colors.colPrimary ?? "#685496"
    property color inactiveColor: Appearance?.m3colors.m3onSurfaceVariant ?? "#45464F"

    opacity: (Appearance.apple && !root.enabled && (root.parent?.enabled ?? true)) ? 0.4 : 1

    PointingHandInteraction {}

    indicator: Item{}
    
    contentItem: RowLayout {
        id: contentItem
        Layout.fillWidth: true
        spacing: 12
        Rectangle {
            id: radio
            Layout.fillWidth: false
            Layout.alignment: Qt.AlignVCenter
            width: Appearance.apple ? 16 : 20
            height: Appearance.apple ? 16 : 20
            radius: Appearance?.rounding.full
            border.color: checked ? root.activeColor : root.inactiveColor
            border.width: !Appearance.apple ? 2 : checked ? 0 : 1
            color: !Appearance.apple ? "transparent" : checked ? (root.pressed ? Appearance.colors.colPrimaryActive : root.activeColor)
                : ColorUtils.applyAlpha(Appearance.colors.colOnSurface, root.pressed ? 0.2 : root.hovered ? 0.1 : 0)

            FocusRing {
                shown: root.visualFocus
                radius: 8
            }

            // Checked indicator
            Rectangle {
                anchors.centerIn: parent
                width: Appearance.apple ? 6 : checked ? 10 : 4
                height: Appearance.apple ? 6 : checked ? 10 : 4
                radius: Appearance?.rounding.full
                color: Appearance.apple ? Appearance.colors.colOnPrimary : Appearance?.colors.colPrimary
                opacity: checked ? 1 : 0

                Behavior on opacity {
                    animation: Appearance?.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                Behavior on width {
                    animation: Appearance?.animation.elementMove.numberAnimation.createObject(this)
                }
                Behavior on height {
                    animation: Appearance?.animation.elementMove.numberAnimation.createObject(this)
                }

            }

            // Hover
            Rectangle {
                visible: !Appearance.apple
                anchors.centerIn: parent
                width: root.hovered ? 40 : 20
                height: root.hovered ? 40 : 20
                radius: Appearance?.rounding.full
                color: Appearance?.m3colors.m3onSurface
                opacity: root.hovered ? 0.1 : 0

                Behavior on opacity {
                    animation: Appearance?.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                Behavior on width {
                    animation: Appearance?.animation.elementMove.numberAnimation.createObject(this)
                }
                Behavior on height {
                    animation: Appearance?.animation.elementMove.numberAnimation.createObject(this)
                }
            }
        }

        StyledText {
            text: root.description
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Appearance?.m3colors.m3onSurface
        }
    }
}