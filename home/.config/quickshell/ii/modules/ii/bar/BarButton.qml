import QtQuick
import qs.modules.common
import qs.kit

/**
 * A button of the menu bar: a capsule of the ink of the bar, over any wallpaper. Highlighted while its panel is open (`toggled`).
 * `pressed` comes at once on pointer down, `clicked` on release, `rightClicked` and `middleClicked` too.
 */
SControl {
    id: root
    property bool toggled: false
    property color ink: MenuBar.ink
    property real horizontalPadding: 8
    property real cap: height / 2 // Radius
    default property alias content: holder.data
    readonly property bool containsMouse: Config.options.bar.tooltips.clickToShow ? down : hovered // For StyledPopup
    signal middleClicked

    focusable: false // The bar has no keyboard
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    implicitWidth: holder.childrenRect.width + horizontalPadding * 2
    implicitHeight: 24
    plate: Rectangle {
        parent: root
        anchors.fill: parent
        radius: Math.min(root.cap, height / 2)
        color: Qt.alpha(root.ink, root.down ? 0.22 : root.toggled ? 0.18 : root.hovered ? 0.12 : 0)
        border.width: Theme.increaseContrast && (root.toggled || root.hovered) ? 1 : 0
        border.color: Qt.alpha(root.ink, 0.6)
        Behavior on color { enabled: !root.down; SFade {} }
    }
    Item {
        id: holder
        x: root.horizontalPadding
        width: root.width - x * 2
        height: root.height
    }
    MouseArea { // SControl does not know this button
        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton
        cursorShape: undefined // Of what is below
        onClicked: root.middleClicked()
    }
}
