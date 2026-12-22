import QtQuick
import QtQuick.Controls
import qs.modules.common

/**
 * Close, minimize and zoom of a window in the Apple design. Hyprland can't minimize or zoom, so those two are always inactive.
 */
Item {
    id: root
    property bool windowActive: true
    property bool closeOnly: false
    signal closeRequested()

    readonly property real circleSize: Appearance.sizes.windowControl
    readonly property real pitch: circleSize + 8
    implicitWidth: closeButton.width + (closeOnly ? 0 : pitch * 2)
    implicitHeight: closeButton.height

    HoverHandler {
        id: groupHover
    }

    AbstractButton {
        id: closeButton
        width: 28
        height: 32
        focusPolicy: Qt.TabFocus
        hoverEnabled: true
        onClicked: root.closeRequested()
        Keys.onReturnPressed: click()
        Keys.onEnterPressed: click()
        Accessible.name: "Закрити вікно"

        Rectangle {
            anchors.centerIn: parent
            width: root.circleSize
            height: root.circleSize
            radius: root.circleSize / 2
            color: closeButton.down ? "#bf4943" : root.windowActive || groupHover.hovered || closeButton.visualFocus ? "#ff5f57" : Appearance.colors.colFillActive

            MaterialSymbol {
                anchors.centerIn: parent
                visible: groupHover.hovered || closeButton.visualFocus
                text: "close"
                iconSize: 12
                color: "#4d0000"
            }
            FocusRing {
                shown: closeButton.visualFocus
            }
        }
    }

    Repeater {
        model: root.closeOnly ? 0 : 2
        Rectangle {
            required property int index
            anchors.verticalCenter: parent.verticalCenter
            x: (closeButton.width - width) / 2 + root.pitch * (index + 1)
            width: root.circleSize
            height: root.circleSize
            radius: root.circleSize / 2
            color: Appearance.colors.colFillActive
        }
    }
}
