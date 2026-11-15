import QtQuick
import "SAnimMath.js" as Anim

/** The row of tabs of macOS 26: a capsule, the plate of the selected tab glides. The plate can be taken and dragged to another tab. */
SControl {
    id: root
    property var tabs: [] // [{ title, icon, badge, value, enabled, tabRole }]
    property var selection
    property bool iconsVisible: true
    property Item backdrop: null // With it the capsule is glass
    property real maximumWidth: 10000
    signal picked(var value)
    readonly property int current: tabs.findIndex(t => t.value === selection)
    readonly property real inset: 3
    readonly property real wanted: { let w = 0; for (let i = 0; i < cells.count; i++) w += cells.itemAt(i)?.wanted ?? 0; return w + inset * 2; }
    readonly property real squeeze: Math.min(1, (Math.min(maximumWidth, wanted) - inset * 2) / Math.max(1, wanted - inset * 2))
    property real grab: -1
    property int over: -1 // The tab under a held pointer
    implicitHeight: m.height + 6
    implicitWidth: Math.min(maximumWidth, wanted)
    role: Accessible.PageTabList
    label: Theme.tr("Вкладки")

    function at(x: real): int { for (let i = 0; i < cells.count; i++) { const c = cells.itemAt(i); if (x < c.x + c.width) return i; } return cells.count - 1; }
    function pick(i: int): void { const t = tabs[i]; if (t && t.enabled !== false && t.value !== selection) picked(t.value); }
    function step(from: int, by: int): void { for (let i = from + by; i >= 0 && i < tabs.length; i += by) if (tabs[i].enabled !== false) return pick(i); }
    onPressed: { if (keyDown) return; over = at(pressPoint.x); const c = cells.itemAt(current); grab = c && over === current ? pressPoint.x - c.x : -1; }
    onPressPointChanged: if (grab >= 0 || over >= 0) over = at(Math.max(0, Math.min(width - 1, pressPoint.x)))
    onReleased: { if (over >= 0 && (inReach || grab >= 0)) pick(over); over = -1; grab = -1; }
    Keys.onLeftPressed: step(current, -1)
    Keys.onRightPressed: step(current, 1)
    Keys.onPressed: e => { if (e.key === Qt.Key_Home) step(-1, 1); else if (e.key === Qt.Key_End) step(tabs.length, -1); else return; e.accepted = true; }

    // The capsule goes along with a pulled drop: the drop never crosses its edge
    SGlass { id: glass; anchors.fill: parent; radius: height / 2; visible: root.backdrop !== null; backdrop: root.backdrop; blurRadius: 14 }
    SHull { id: bed; anchors.fill: parent; radius: height / 2; visible: root.backdrop === null; color: Theme.fill; borderWidth: Theme.increaseContrast ? 1 : 0; borderColor: Theme.controlBorder }
    SLiquidSelection { // Flows to the tab, the leading edge first. Under a finger it swells and trails behind it
        id: plate
        readonly property Item cell: { cells.count; return cells.itemAt(root.over >= 0 && root.grab < 0 && root.down && root.tabs[root.over]?.enabled !== false ? root.over : root.current); } // Comes to a pressed tab at once
        readonly property bool dragged: root.grab >= 0 // Once taken it is held wherever the pointer goes
        readonly property real wide: cell?.width ?? 0
        readonly property real place: dragged ? Anim.rubberClamp(root.inset + root.pressPoint.x - root.grab, root.inset, root.width - wide - root.inset, 34) : root.inset + (cell?.x ?? 0)
        target: root.current >= 0 ? Qt.rect(place, root.inset, wide, root.height - root.inset * 2) : Qt.rect(0, 0, 0, 0)
        onTargetChanged: if (!ready.done) snap()
        held: dragged || (root.over >= 0 && root.down)
        readonly property rect outline: Qt.rect(x - root.inset, y - root.inset, width + root.inset * 2, height + root.inset * 2)
        onOutlineChanged: (root.backdrop ? glass : bed).pull(0, visible ? outline : Qt.rect(0, 0, 0, 0), height / 2 + root.inset)
        labels: names
        opacity: root.backdrop ? 0.75 : 1
        SFocusRing { shown: root.focusVisible; gap: 0 }
    }
    Timer { id: ready; property bool done: false; interval: 80; running: true; onTriggered: done = true }
    Row {
        id: names
        x: root.inset; height: parent.height
        Repeater {
            id: cells
            model: root.tabs
            Item {
                id: cell
                required property var modelData
                required property int index
                readonly property real wanted: name.implicitWidth + (picture.visible ? root.m.icon + 5 : 0) + (count.visible ? count.width + 5 : 0) + 26
                readonly property bool current: index === root.current
                width: wanted * root.squeeze; height: parent?.height ?? 0
                opacity: modelData.enabled === false ? Theme.disabledOpacity : 1
                Accessible.role: Accessible.PageTab
                Accessible.name: modelData.title + (modelData.badge ? ", " + modelData.badge : "")
                Accessible.selected: current
                Row {
                    id: line
                    readonly property real room: cell.width - 12
                    anchors.centerIn: parent
                    spacing: 5
                    SIcon { id: picture; visible: root.iconsVisible && (cell.modelData.icon ?? "") !== ""; name: cell.modelData.icon ?? ""; size: root.m.icon; filled: cell.current; color: cell.current ? Theme.accent : Theme.label; anchors.verticalCenter: parent.verticalCenter }
                    SText {
                        id: name
                        visible: text !== "" && (root.squeeze === 1 || cell.width > 44 || !picture.visible)
                        text: cell.modelData.title ?? ""
                        font.pixelSize: root.m.font; font.weight: 500 // The same weight always: the width must not jump
                        elide: Text.ElideRight
                        width: root.squeeze === 1 ? implicitWidth : Math.min(implicitWidth, Math.max(0, line.room - (root.iconsVisible && cell.modelData.icon ? root.m.icon + 5 : 0) - (count.visible ? count.width + 5 : 0)))
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Rectangle {
                        id: count
                        visible: (cell.modelData.badge ?? "") !== ""
                        height: Math.round(15 * Theme.textScale); width: Math.max(height, number.implicitWidth + 8); radius: height / 2
                        color: Theme.red
                        anchors.verticalCenter: parent.verticalCenter
                        SText { id: number; anchors.centerIn: parent; text: cell.modelData.badge ?? ""; style: "caption"; emphasized: true; color: Theme.onColor(Theme.red) }
                    }
                }
            }
        }
    }
}
