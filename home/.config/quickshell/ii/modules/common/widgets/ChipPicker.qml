import qs.kit
import QtQuick

/** Several of many: a button with a symbol for each. The list keeps the order in which they were pressed. choices: [{ value, name, icon }] */
Flow {
    id: root
    property var choices: []
    property var selections: []
    property string label
    signal picked(var list)
    spacing: 4
    Accessible.role: Accessible.Grouping
    Accessible.name: label
    Repeater {
        model: root.choices
        SControl {
            id: chip
            required property var modelData
            readonly property int at: Array.from(root.selections).indexOf(modelData.value)
            readonly property bool isOn: at >= 0
            implicitWidth: Math.round(36 * Math.max(1, Theme.textScale))
            implicitHeight: implicitWidth
            role: Accessible.CheckBox
            label: modelData.name
            Accessible.checkable: true
            Accessible.checked: isOn
            onClicked: {
                const list = Array.from(root.selections);
                root.picked(isOn ? list.filter(v => v !== modelData.value) : [...list, modelData.value]);
            }
            plate: Rectangle {
                parent: chip
                anchors.fill: parent
                radius: Theme.radius.small
                readonly property color base: chip.isOn ? Theme.accent : Theme.fill
                color: chip.down ? Theme.mix(base, Theme.label, 0.2) : chip.hovered ? Theme.mix(base, Theme.label, 0.08) : base
                Behavior on color { enabled: !chip.down; SFade {} }
                border { width: Theme.increaseContrast ? 1 : 0; color: Theme.controlBorder }
                SFocusRing { shown: chip.focusVisible }
            }
            SIcon { anchors.centerIn: parent; name: chip.modelData.icon; size: 20; filled: true; color: chip.isOn ? Theme.onColor(Theme.accent) : Theme.label }
            SHelpTag { text: chip.modelData.name }
        }
    }
}
