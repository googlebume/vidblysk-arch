import QtQuick

/** A slider tile of SQuickPanel: the icon follows the level, a click on it goes to 0 and back. */
Item {
    id: root
    property string text
    property var icons: ["volume_off", "volume_down", "volume_up"] // Nothing, up to a half, more
    property real value: 0.5
    property Item bed: null // The surface it lies on
    property Item backdrop: null // What the drop of the slider bends
    property real kept: 0.5
    signal edited(real value)
    readonly property string icon: icons[value <= 0.001 ? 0 : value < 0.5 ? 1 : 2] ?? icons[0]
    readonly property alias slider: slider
    implicitHeight: 40
    function change(v: real): void { Theme.write(root, "value", v); edited(v); }
    SControl {
        id: mute
        hull: root.bed; preventStealing: true
        width: 34; height: 34; anchors.verticalCenter: parent.verticalCenter
        label: root.text + (root.value > 0.001 ? Theme.tr(": вимкнути") : Theme.tr(": увімкнути"))
        onClicked: if (root.value > 0.001) { root.kept = root.value; root.change(0); } else root.change(root.kept)
        plate: Rectangle { parent: mute; anchors.fill: parent; radius: width / 2; color: mute.down ? Theme.fillPressed : mute.hovered ? Theme.fill : "transparent"; SFocusRing { shown: mute.focusVisible } }
        SIcon { anchors.centerIn: parent; name: root.icon; size: 20; filled: true }
    }
    SSlider {
        id: slider
        x: 40; width: parent.width - x - 6; anchors.verticalCenter: parent.verticalCenter
        controlSize: "regular"; design: "glass"; backdrop: root.backdrop; labelsHidden: true; text: root.text; label: root.text
        value: root.value
        onEdited: v => root.change(v)
    }
}
