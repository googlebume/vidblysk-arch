import QtQuick

/** .pickerStyle(.inline): the options are rows of the list around them, the chosen one has a check mark */
FocusScope {
    id: root
    required property SPicker picker
    property int cursor: Math.max(0, picker.currentIndex)
    readonly property real inset: 4
    implicitWidth: 240
    implicitHeight: column.implicitHeight + inset * 2
    Accessible.role: Accessible.List
    Accessible.name: picker.text
    function go(direction: int): void {
        const at = picker.next(cursor, direction);
        if (at < 0) return;
        cursor = at;
        if (!picker.multiple) picker.pick(at); // With many the arrows only move, Space picks
        const row = rows.itemAt(at);
        row.forceActiveFocus(Qt.TabFocusReason);
        row.byKeyboard = true;
    }
    Rectangle { anchors.fill: parent; radius: Theme.radius.control + 2; color: Theme.fill2; border.width: 1; border.color: Theme.separator }
    Column {
        id: column
        x: root.inset
        y: root.inset
        width: root.width - root.inset * 2
        Repeater {
            id: rows
            model: root.picker.items
            SControl {
                focusOnPress: root.picker.focusOnPress
                id: row
                required property var modelData
                required property int index
                readonly property bool on: root.picker.has(index)
                width: column.width
                implicitHeight: m.height
                enabled: modelData.enabled
                controlSize: root.picker.controlSize
                label: modelData.text
                role: root.picker.multiple ? Accessible.CheckBox : Accessible.RadioButton
                Accessible.checkable: true
                Accessible.checked: on
                activeFocusOnTab: activeFocus || enabled && index === root.cursor
                onClicked: { root.cursor = index; root.picker.pick(index); }
                Keys.onDownPressed: root.go(1)
                Keys.onUpPressed: root.go(-1)
                Rectangle { visible: row.index > 0; x: 10; width: parent.width - 20; height: 1; color: Theme.separator }
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.concentric(Theme.radius.control + 2, root.inset)
                    color: row.down ? Theme.fillPressed : row.hovered ? Theme.fill2 : "transparent"
                    Behavior on color { enabled: !row.down; SFade {} }
                    SFocusRing { shown: row.focusVisible; gap: -3 }
                }
                Row {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: row.m.gap + 2
                    SIcon { visible: row.modelData.icon !== ""; name: row.modelData.icon; size: row.m.icon; color: row.modelData.color ?? Theme.label2; anchors.verticalCenter: parent.verticalCenter }
                    SText { text: row.modelData.text; font.pixelSize: row.m.font; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, row.width - 50 - (row.modelData.icon ? row.m.icon + 7 : 0)); elide: Text.ElideRight }
                }
                SIcon {
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    name: "check"
                    size: row.m.icon
                    weight: 700
                    color: root.picker.tint
                    opacity: row.on ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
                }
            }
        }
    }
}
