pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.modules.common
import qs.services
import qs.kit

Rectangle {
    id: root
    required property var clientDimensions

    property bool showLabel: Config.options.regionSelector.targetRegions.showLabel
    property bool showIcon: false
    property bool targeted: false
    property color borderColor
    property color fillColor: "transparent"
    property string text: ""
    property real textPadding: 10
    z: 2
    color: fillColor
    border.color: borderColor
    border.width: targeted ? 4 : 2
    radius: Theme.radius.small

    Behavior on color { SFade {} }

    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
    x: clientDimensions.at[0]
    y: clientDimensions.at[1]
    width: clientDimensions.size[0]
    height: clientDimensions.size[1]

    Loader {
        x: root.textPadding
        y: root.textPadding
        active: root.showLabel
        sourceComponent: Rectangle {
            radius: Theme.concentric(root.radius, root.textPadding) || Theme.radius.small
            color: Qt.alpha(Theme.raisedBg, Theme.reduceTransparency || Theme.increaseContrast ? 1 : 0.85)
            border.width: 1
            border.color: Theme.separator
            implicitWidth: Math.min(label.implicitWidth + 20, root.width - root.textPadding * 2)
            implicitHeight: label.implicitHeight + 10
            clip: true

            Row {
                id: label
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                Loader {
                    active: root.showIcon
                    visible: active
                    sourceComponent: IconImage {
                        implicitSize: 18
                        source: Quickshell.iconPath(AppSearch.guessIcon(root.text), "image-missing")
                    }
                }
                SText { anchors.verticalCenter: parent.verticalCenter; text: root.text }
            }
        }
    }
}
