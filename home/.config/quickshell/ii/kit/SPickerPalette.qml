import QtQuick

/** .pickerStyle(.palette): a row of symbols or colors, as in a menu */
FocusScope {
    id: root
    required property SPicker picker
    property int cursor: Math.max(0, picker.currentIndex)
    readonly property real side: picker.m.height
    implicitWidth: flow.implicitWidth
    implicitHeight: flow.implicitHeight
    Accessible.role: Accessible.Grouping
    Accessible.name: picker.text
    function go(direction: int): void {
        const at = picker.next(cursor, direction);
        if (at < 0) return;
        cursor = at;
        if (!picker.multiple) picker.pick(at);
        const item = cells.itemAt(at);
        item.forceActiveFocus(Qt.TabFocusReason);
        item.byKeyboard = true;
    }
    Row {
        id: flow
        spacing: 4
        Repeater {
            id: cells
            model: root.picker.items
            SControl {
                focusOnPress: root.picker.focusOnPress
                id: cell
                required property var modelData
                required property int index
                readonly property bool on: root.picker.has(index)
                readonly property bool swatch: modelData.icon === "" && modelData.color !== null
                readonly property bool plated: on && !swatch && root.picker.paletteEffect === "automatic"
                implicitWidth: root.side
                implicitHeight: root.side
                enabled: modelData.enabled
                controlSize: root.picker.controlSize
                tint: root.picker.tint
                plate: tile
                intent: modelData.intent
                pressColor: plated ? "transparent" : Theme.intentColor(intent)
                hull: root.picker.hull
                property bool liquidApart: true // They stand 4 px from each other: necks between all of them would be noise
                label: modelData.text || modelData.icon
                role: root.picker.multiple ? Accessible.CheckBox : Accessible.RadioButton
                Accessible.checkable: true
                Accessible.checked: on
                activeFocusOnTab: activeFocus || enabled && index === root.cursor
                onClicked: { root.cursor = index; root.picker.pick(index); }
                Keys.onRightPressed: root.go(1)
                Keys.onLeftPressed: root.go(-1)
                Loader { active: cell.modelData.text !== ""; sourceComponent: SHelpTag { target: cell; text: cell.modelData.text } } // A color says nothing about its name
                Rectangle {
                    id: tile
                    anchors.fill: parent
                    radius: cell.swatch ? width / 2 : Math.min(cell.m.radius, width / 2)
                    color: cell.plated ? Theme.mix(Theme.windowActive ? cell.tint : Theme.selection, Theme.dark ? "#ffffff" : "#000000", cell.down ? 0.2 : 0)
                        : cell.down ? cell.pressFill(Theme.fillPressed) : cell.hovered ? Theme.fill : "transparent"
                    Behavior on color { enabled: !cell.down; SFade {} }
                    SFocusRing { shown: cell.focusVisible; gap: -2 }
                }
                SIcon {
                    anchors.centerIn: parent
                    visible: !cell.swatch
                    name: cell.modelData.icon
                    size: cell.m.icon + 2
                    filled: cell.on && root.picker.paletteEffect !== "custom"
                    color: cell.plated ? (Theme.windowActive ? Theme.onColor(cell.tint) : Theme.selectionInk) : cell.modelData.color ?? (cell.on && root.picker.paletteEffect === "symbolVariant" ? cell.tint : Theme.label)
                }
                Rectangle { // A color: a ring around the chosen one
                    property real gap: cell.on ? 0 : 3
                    anchors.centerIn: parent
                    visible: cell.swatch
                    width: root.side * 0.86 - gap
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: 2
                    border.color: cell.modelData.color ?? "transparent"
                    opacity: cell.on ? 1 : 0
                    Behavior on gap { SSpring { response: 0.25; dampingFraction: 0.7 } }
                    Behavior on opacity { NumberAnimation { duration: Theme.duration(120) } }
                }
                Rectangle {
                    anchors.centerIn: parent
                    visible: cell.swatch
                    width: Math.round(root.side * 0.54 / 2) * 2
                    height: width
                    radius: width / 2
                    color: cell.modelData.color ?? "transparent"
                    border.width: 1
                    border.color: Theme.separator
                }
            }
        }
    }
}
