import QtQuick

/** .searchScopes($scope): the bar under a search field. Arrows change the scope */
Item {
    id: root
    property var scopes: [] // Strings
    property int selection: 0
    property string controlSize: "small"
    readonly property var m: Theme.metrics(controlSize)
    signal picked(int index)
    function pick(i: int): void { if (i < 0 || i >= scopes.length || i === selection) return; Theme.write(root, "selection", i); picked(i); }
    implicitHeight: m.height
    implicitWidth: row.implicitWidth
    activeFocusOnTab: enabled
    property bool byKeyboard: false
    onFocusChanged: byKeyboard = focus
    Keys.onLeftPressed: pick(selection - 1)
    Keys.onRightPressed: pick(selection + 1)
    Accessible.role: Accessible.PageTabList
    Accessible.name: Theme.tr("Де шукати")
    Rectangle { // Slides to the chosen scope
        readonly property Item cell: tabs.count > root.selection ? tabs.itemAt(root.selection) : null
        x: cell?.x ?? 0
        width: cell?.width ?? 0
        height: root.height
        radius: height / 2
        color: Theme.fillPressed
        Behavior on x { enabled: root.visible; SSpring { response: 0.3; dampingFraction: 0.85 } }
        Behavior on width { enabled: root.visible; SSpring { response: 0.3; dampingFraction: 0.85 } }
        SFocusRing { shown: root.activeFocus && root.byKeyboard }
    }
    Row {
        id: row
        spacing: 2
        Repeater {
            id: tabs
            model: root.scopes
            SControl {
                id: tab
                required property string modelData
                required property int index
                focusable: false
                role: Accessible.PageTab
                label: modelData
                Accessible.selected: index === root.selection
                width: name.implicitWidth + root.m.padding * 2
                height: root.m.height
                onClicked: root.pick(index)
                Rectangle { anchors.fill: parent; radius: height / 2; color: tab.down ? Theme.fill : tab.hovered && tab.index !== root.selection ? Theme.fill2 : "transparent"; Behavior on color { enabled: !tab.down; SFade {} } }
                SText { id: name; anchors.centerIn: parent; text: tab.modelData; font.pixelSize: root.m.font; font.weight: 500; color: tab.index === root.selection ? Theme.label : Theme.label2 }
            }
        }
    }
}
