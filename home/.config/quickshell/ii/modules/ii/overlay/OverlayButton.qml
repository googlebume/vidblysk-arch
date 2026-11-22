import QtQuick
import qs.modules.common.widgets
import qs.kit

/** Symbol button of the overlay: no plate at rest, a gray one while it is on. The press is the one of the kit. */
SControl {
    id: root
    property string icon
    property bool toggled: false
    property bool checkable: false
    property bool wasOn: false
    onToggledChanged: if (toggled) wasOn = true
    property real size: 30
    property real iconSize: 20
    property real radius: size / 2

    implicitWidth: size
    implicitHeight: size
    plate: bed
    Accessible.checkable: checkable
    Accessible.checked: toggled

    Rectangle {
        id: bed
        anchors.fill: parent
        radius: Math.min(root.radius, height / 2)
        color: root.down ? Theme.fillPressed : root.toggled ? (root.hovered ? Theme.fillPressed : Theme.fillHover) : root.hovered ? Theme.fill : Qt.alpha(Theme.fill, 0)
        border.width: Theme.increaseContrast && root.toggled ? 1 : 0
        border.color: Theme.controlBorder
        Behavior on color { enabled: !root.down; SFade {} }
        Loader {
            anchors.fill: parent
            active: root.wasOn && !Theme.increaseContrast // A press holds on to the rim, so it stays once it is there
            sourceComponent: GlassRim { radius: bed.radius; strength: 0.55; visible: root.toggled }
        }
        SFocusRing { shown: root.focusVisible; targetRadius: bed.radius }
    }
    SIcon { anchors.centerIn: parent; name: root.icon; size: root.iconSize; filled: root.toggled }
    SHelpTag { text: root.label }
}
