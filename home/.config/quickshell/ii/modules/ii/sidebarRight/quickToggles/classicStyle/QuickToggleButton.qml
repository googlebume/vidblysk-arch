import qs.kit
import QtQuick

/** A round button on a shared surface: a toggle of the classic panel, a button of the sidebar header. Right click: `altAction`. */
SControl {
    id: root
    property string buttonIcon
    property bool toggled: false
    property var altAction: null
    property string toolTip
    readonly property color ink: toggled ? Theme.accentInk : Theme.label
    implicitWidth: 40
    implicitHeight: 40
    hull: parent?.hull ?? null
    label: toolTip
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onRightClicked: if (altAction) altAction()
    Keys.onMenuPressed: if (altAction) altAction()
    Accessible.checkable: toggled
    Accessible.checked: toggled
    plate: Rectangle {
        parent: root
        anchors.fill: parent
        radius: height / 2
        color: {
            if (root.toggled) return Theme.mix(Theme.accent, Theme.dark ? "#ffffff" : "#000000", root.down ? 0.2 : root.hovered ? 0.08 : 0);
            return root.down ? root.pressFill(Theme.fillPressed) : root.hovered ? Theme.fill : Qt.alpha(Theme.fill, 0);
        }
        Behavior on color { enabled: !root.down; SFade {} }
        SFocusRing { shown: root.focusVisible }
    }
    SIcon {
        visible: name !== ""
        anchors.centerIn: parent
        name: root.buttonIcon
        size: root.height * 0.55
        filled: root.toggled
        color: root.ink
        Behavior on color { SFade {} }
    }
    SHelpTag { text: root.toolTip }
}
