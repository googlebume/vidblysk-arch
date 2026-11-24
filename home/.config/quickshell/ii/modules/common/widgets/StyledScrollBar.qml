import QtQuick
import QtQuick.Controls
import qs.kit
import qs.modules.common

/** Scroll bar of macOS: shows while something scrolls, widens under the pointer. */
ScrollBar {
    id: root
    readonly property bool wide: hovered || pressed
    policy: ScrollBar.AsNeeded
    topPadding: Appearance.rounding.normal // Stays out of the round corners
    bottomPadding: topPadding
    active: wide
    minimumSize: 28 / Math.max(28, availableHeight)
    onPositionChanged: rest.restart()
    Timer { id: rest; interval: 900 }

    contentItem: Rectangle {
        implicitWidth: root.wide ? 9 : 6
        implicitHeight: root.visualSize
        radius: width / 2
        color: Qt.alpha(Theme.label, (Theme.increaseContrast ? 0.35 : 0) + (root.pressed ? 0.62 : root.hovered ? 0.52 : 0.38))
        opacity: root.policy === ScrollBar.AlwaysOn || ((root.active || rest.running) && root.size < 1) ? 1 : 0
        Behavior on implicitWidth { SSpring { response: 0.25 } }
        Behavior on color { SFade {} }
        Behavior on opacity { NumberAnimation { duration: Theme.duration(260) } }
    }
}
