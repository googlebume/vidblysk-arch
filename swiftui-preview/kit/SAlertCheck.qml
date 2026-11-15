import QtQuick

/** Checkbox with a title for alerts: dialogSuppressionToggle. */
SControl {
    id: root
    property bool isOn: false
    property string text
    label: text
    role: Accessible.CheckBox
    Accessible.checked: isOn
    implicitHeight: Math.max(box.height, title.implicitHeight)
    implicitWidth: box.width + 7 + title.implicitWidth
    onClicked: isOn = !isOn
    Rectangle {
        id: box
        width: 15; height: 15; radius: 4.5
        anchors.verticalCenter: parent.verticalCenter
        color: root.isOn ? Theme.mix(root.tint, Theme.dark ? "#ffffff" : "#000000", root.down ? 0.2 : 0) : root.down ? Theme.fillPressed : root.hovered ? Theme.fillHover : Theme.fill
        border.width: root.isOn ? 0 : 1; border.color: Theme.controlBorder
        SIcon { anchors.centerIn: parent; name: "check"; size: 13; weight: 700; color: Theme.onColor(root.tint); visible: root.isOn }
        SFocusRing { shown: root.focusVisible }
    }
    SText { id: title; x: box.width + 7; width: root.width - x; anchors.verticalCenter: parent.verticalCenter; text: root.text; style: "callout"; wrapMode: Text.WordWrap }
}
