import QtQuick

/**
 * Tabs of documents under the title bar. `model` is a ListModel with title, icon, edited: the strip moves and removes its rows itself.
 * Equal widths; drag to reorder; the cross at the left; after a click on it the widths wait until the pointer leaves, so the next cross comes under it.
 */
FocusScope {
    id: root
    property ListModel model
    property int current: 0
    property bool addVisible: true
    property real minimumTab: 96
    property int lastTab: 1 // How many tabs cannot be closed
    signal addRequested
    signal closed(string title)
    signal reordered(int from, int to)
    readonly property int count: model?.count ?? 0
    readonly property real room: width - (addVisible ? 34 : 0) - 6
    property real held: 0 // Width while the pointer is over the strip after a close
    readonly property real step: held > 0 ? held : Math.max(minimumTab, room / Math.max(1, count))
    implicitHeight: Math.max(32, Math.round(Theme.textSize("body") * 1.5 + 12))
    activeFocusOnTab: true
    property bool byKeyboard: false
    Timer { id: started; property bool yes: false; interval: 80; running: true; onTriggered: yes = true }
    onActiveFocusChanged: byKeyboard = activeFocus
    Accessible.role: Accessible.PageTabList
    Accessible.name: Theme.tr("Вкладки документів")

    function close(i: int): void {
        if (count <= lastTab || i < 0) return;
        const title = model.get(i).title;
        if (over.hovered) held = step;
        const old = cells.itemAt(i);
        if (old && visible && !Theme.reduceMotion) ghost.createObject(field, { x: old.x, wide: old.width, title: title, lit: i === current });
        const next = i < current || current === count - 1 ? current - 1 : current;
        model.remove(i);
        current = Math.max(0, next);
        closed(title);
    }
    function shift(from: int, to: int): void {
        if (to < 0 || to >= count || from === to) return;
        model.move(from, to, 1);
        if (current === from) current = to; else if (from < current && to >= current) current--; else if (from > current && to <= current) current++;
        reordered(from, to);
    }
    function reveal(): void { if (cells.itemAt(current)) list.scrollToPoint(Math.max(Math.min(list.contentOffsetX, current * step), (current + 1) * step - list.width), 0, true); }
    property Item lastTab_: null
    onCurrentChanged: { flowTo(); Qt.callLater(reveal); }
    // The plate flows between tabs. The tab that is dragged takes its plate with it
    function flowTo(): void {
        const from = lastTab_, to = cells.itemAt(current);
        lastTab_ = to;
        if (!from || !to || from === to || from.moving || to.moving) return;
        flow.go(plateOf(from), () => { const tab = cells.itemAt(root.current); return tab && !tab.moving ? root.plateOf(tab) : null; });
    }
    function plateOf(tab: Item): rect { return Qt.rect(tab.x + 3, 3, tab.width - 6, tab.height - 6); }
    Component { // A closed tab shrinks away while the others come together
        id: ghost
        Item {
            id: gone
            property real wide
            property string title
            property bool lit
            property real rest: 1
            width: wide * rest; height: root.height; z: -1
            opacity: rest
            onRestChanged: if (rest < 0.01) destroy()
            Behavior on rest { SSpring { response: 0.3; epsilon: 0.004 } }
            Component.onCompleted: rest = 0
            clip: true
            Rectangle { anchors.fill: parent; anchors.margins: Math.min(3, parent.width / 2); radius: height / 2; color: gone.lit ? Theme.segment : "transparent" }
            SText { anchors.centerIn: parent; text: gone.title; font.weight: 500; color: Theme.label2 }
        }
    }
    HoverHandler { id: over; onHoveredChanged: if (!hovered) root.held = 0 }
    Keys.onPressed: e => {
        const command = e.modifiers & Qt.ControlModifier;
        byKeyboard = true;
        if (e.key === Qt.Key_Left && e.modifiers & Qt.ShiftModifier) shift(current, current - 1);
        else if (e.key === Qt.Key_Right && e.modifiers & Qt.ShiftModifier) shift(current, current + 1);
        else if (e.key === Qt.Key_Left) current = Math.max(0, current - 1);
        else if (e.key === Qt.Key_Right) current = Math.min(count - 1, current + 1);
        else if (e.key === Qt.Key_Home) current = 0;
        else if (e.key === Qt.Key_End) current = count - 1;
        else if ((e.key === Qt.Key_W && command) || e.key === Qt.Key_Delete || e.key === Qt.Key_Backspace) close(current);
        else if (e.key === Qt.Key_T && command) addRequested();
        else return;
        e.accepted = true;
    }
    Rectangle { anchors.fill: parent; anchors.leftMargin: 3; anchors.rightMargin: root.addVisible ? 34 : 3; radius: height / 2; color: Theme.fill2 }
    SScrollView {
        id: list
        x: 3; width: root.room; height: parent.height
        axes: "horizontal"
        activeFocusOnTab: false
        scrollIndicators: "hidden"
        Item {
            id: field
            width: root.step * root.count; height: root.height
            SFlowSelection { id: flow; corner: height / 2; color: Theme.segment; border.width: 1; border.color: Theme.separator; reach: 1.8 }
            Repeater {
                id: cells
                model: root.model
                Item {
                    id: tab
                    required property int index
                    required property string title
                    required property string icon
                    required property bool edited
                    readonly property bool current: index === root.current
                    readonly property alias moving: area.moving
                    property real dragX: 0
                    property bool born: false
                    x: area.moving ? dragX : index * root.step
                    z: area.moving ? 2 : current ? 1 : 0
                    width: root.step; height: root.height
                    opacity: born ? 1 : 0
                    scale: born || Theme.reduceMotion ? 1 : 0.6
                    Behavior on scale { enabled: started.yes; SSpring { response: 0.32; dampingFraction: 0.62; epsilon: 0.001 } }
                    Component.onCompleted: { born = true; if (current) root.lastTab_ = tab; }
                    Behavior on x { enabled: tab.born && !area.moving && !Theme.reduceMotion; SSpring { response: 0.34; dampingFraction: 0.78 } }
                    Behavior on width { enabled: tab.born && !Theme.reduceMotion; SSpring { response: 0.34; dampingFraction: 1 } }
                    Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
                    Accessible.role: Accessible.PageTab
                    Accessible.name: title
                    Accessible.selected: current
                    Item { // The body of the tab. It goes along with the pulled cross, but not over the edge of the strip
                        id: crossHull
                        anchors.fill: parent; anchors.margins: 3
                        property var pulls: [null, null]
                        readonly property var kept: pulls.map(p => {
                            if (!p) return null;
                            const x = Math.max(-2, p.box.x), y = Math.max(-2, p.box.y);
                            return { box: Qt.rect(x, y, Math.min(width + 2, p.box.x + p.box.width) - x, Math.min(height + 2, p.box.y + p.box.height) - y), radius: p.radius };
                        })
                        readonly property alias bed: chosenBed
                        SHull { // Under the pointer
                            anchors.fill: parent
                            radius: height / 2
                            pulls: crossHull.kept
                            color: tab.current ? "transparent" : area.pressed ? Theme.fillPressed : area.containsMouse || cross.hovered ? Theme.fill : "transparent"
                            Behavior on color { enabled: !area.pressed; SFade {} }
                        }
                        SHull {
                            id: chosenBed
                            anchors.fill: parent
                            radius: height / 2
                            pulls: crossHull.kept
                            visible: tab.current && !(flow.flowing && !area.moving)
                            color: Theme.segment
                            borderWidth: 1; borderColor: Theme.separator
                        }
                    }
                    Rectangle { anchors.fill: parent; anchors.margins: 3; radius: height / 2; color: "transparent"; SFocusRing { shown: root.activeFocus && root.byKeyboard && tab.current; gap: -2 } }
                    MouseArea {
                        id: area
                        cursorShape: Qt.PointingHandCursor
                        property bool moving: false
                        property real grab
                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onPressed: e => { if (e.button === Qt.MiddleButton) return; root.forceActiveFocus(Qt.MouseFocusReason); root.byKeyboard = false; root.current = tab.index; grab = e.x; }
                        onPositionChanged: e => {
                            if (!(pressedButtons & Qt.LeftButton)) return;
                            if (!moving && Math.abs(e.x - grab) < 5) return;
                            const x = mapToItem(tab.parent, e.x, 0).x - grab;
                            tab.dragX = Math.max(0, Math.min(root.step * (root.count - 1), x)) // Stays inside of the strip;
                            moving = true;
                            root.shift(tab.index, Math.max(0, Math.min(root.count - 1, Math.round(tab.dragX / root.step))));
                        }
                        onReleased: moving = false
                        onCanceled: moving = false
                        onClicked: e => { if (e.button === Qt.MiddleButton) root.close(tab.index); }
                    }
                    SControl {
                        id: cross
                        x: 9; width: 18; height: 18
                        anchors.verticalCenter: parent.verticalCenter
                        focusable: false
                        visible: root.count > root.lastTab
                        opacity: area.containsMouse || hovered || lift > 0.02 || (tab.current && root.byKeyboard && root.activeFocus) ? 1 : 0
                        label: Theme.tr("Закрити вкладку ") + tab.title
                        onClicked: root.close(tab.index)
                        plate: crossBed
                        hull: crossHull
                        Rectangle { id: crossBed; anchors.fill: parent; radius: 9; color: cross.down ? Theme.fillPressed : cross.hovered ? Theme.fillHover : "transparent" }
                        SIcon { anchors.centerIn: parent; name: "close"; size: 13; weight: 600; color: Theme.label2 }
                    }
                    Rectangle { visible: tab.edited && cross.opacity === 0; x: 15; width: 6; height: 6; radius: 3; anchors.verticalCenter: parent.verticalCenter; color: Theme.label3 }
                    Row {
                        anchors.centerIn: parent
                        spacing: 5
                        SIcon { visible: tab.icon !== ""; name: tab.icon; size: 14; color: tab.current ? Theme.label : Theme.label2; anchors.verticalCenter: parent.verticalCenter }
                        SText { text: tab.title; elide: Text.ElideRight; width: Math.min(implicitWidth, tab.width - 62 - (tab.icon !== "" ? 19 : 0)); color: tab.current ? Theme.label : Theme.label2; font.weight: 500 }
                    }
                }
            }
        }
    }
    SButton { visible: root.addVisible; anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter } icon: "add"; intent: ""; label: Theme.tr("Нова вкладка"); buttonStyle: "borderless"; width: 28; height: 28; focusable: false; onTriggered: root.addRequested() }
    SForbiddenArea {}
}
