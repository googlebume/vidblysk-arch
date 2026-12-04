import QtQuick
import QtQuick.Controls
import qs.modules.common
import qs.modules.common.functions

ScrollBar {
    id: root

    policy: ScrollBar.AsNeeded
    topPadding: Appearance.rounding.normal
    bottomPadding: Appearance.rounding.normal
    active: hovered || pressed

    // Apple mode: also show while scrolling
    onPositionChanged: if (Appearance.apple) scrolledTimer.restart()
    Timer {
        id: scrolledTimer
        interval: 800
    }

    contentItem: Rectangle {
        implicitWidth: !Appearance.apple ? 4 : (root.hovered || root.pressed) ? 8 : 6
        implicitHeight: root.visualSize
        radius: width / 2
        color: Appearance.colors.colOnSurfaceVariant
        
        opacity: root.policy === ScrollBar.AlwaysOn || ((root.active || scrolledTimer.running) && root.size < 1.0) ? (Appearance.apple && root.pressed ? 0.7 : 0.5) : 0
        Behavior on opacity {
            NumberAnimation {
                duration: Appearance.duration(350)
                easing.type: Appearance.animation.elementMoveFast.type
                easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
            }
        }
    }
}
