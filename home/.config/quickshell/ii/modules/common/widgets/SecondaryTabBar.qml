import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.models

TabBar {
    id: root
    property real indicatorPadding: Appearance.apple ? 5 : 8
    Layout.fillWidth: true

    background: Item {
        WheelHandler {
            onWheel: (event) => {
                if (event.angleDelta.y < 0) root.incrementCurrentIndex();
                else if (event.angleDelta.y > 0) root.decrementCurrentIndex();
            }
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        }

        Rectangle { // Apple mode: the tabs are segments in a track
            visible: Appearance.apple
            anchors.fill: parent
            anchors.margins: 3
            radius: height / 2
            color: Appearance.colors.colFill
        }

        Loader {
            active: Appearance.apple
            sourceComponent: LiquidSelection {
                labels: root.contentItem
                readonly property real segment: root.width / Math.max(root.count, 1)
                target: Qt.rect(root.currentIndex * segment + root.indicatorPadding, root.indicatorPadding, segment - root.indicatorPadding * 2, root.height - root.indicatorPadding * 2)
            }
        }

        Rectangle {
            id: activeIndicator
            visible: !Appearance.apple
            z: 9999
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Appearance.apple ? root.indicatorPadding : 0
            topLeftRadius: Appearance.apple ? height / 2 : height
            topRightRadius: topLeftRadius
            bottomLeftRadius: Appearance.apple ? height / 2 : 0
            bottomRightRadius: bottomLeftRadius
            color: Appearance.apple ? Appearance.colors.colSegment : Appearance.colors.colPrimary
            border.width: Appearance.apple ? 1 : 0
            border.color: Appearance.colors.colSeparator
            // Animation
            property real baseWidth: root.width / root.count
            AnimatedTabIndexPair {
                id: idxPair
                index: root.currentIndex
                idx1Duration: Appearance.reduceMotion ? 0 : Appearance.duration(200)
                idx2Duration: Appearance.reduceMotion ? 0 : Appearance.duration(200)
            }
            height: Appearance.apple ? parent.height - root.indicatorPadding * 2 : 3
            x: Math.min(idxPair.idx1, idxPair.idx2) * baseWidth + root.indicatorPadding
            width: ((Math.max(idxPair.idx1, idxPair.idx2) + 1) * baseWidth - root.indicatorPadding) - x
        }

        Rectangle { // Tabbar bottom border
            id: tabBarBottomBorder
            visible: !Appearance.apple
            z: 9998
            anchors.bottom: parent.bottom
            height: 1
            anchors {
                left: parent.left
                right: parent.right
            }
            color: Appearance.colors.colOutlineVariant
        }
    }
}
