import QtQuick
import "SMenuMotion.js" as Motion

/**
 * A tile of SQuickPanel: icon in a circle, name and state. One cell: only the icon. A click switches it, a long press, the arrow or
 * the Down key opens the details inside the tile. While the panel is edited it is dragged, resized at the right edge and removed.
 * It goes to `place` on springs that keep their speed, so the order may change on the way.
 */
SControl {
    id: root
    property var panel
    property string type
    property var info: ({}) // { name, icon, status, details: [{ text, icon, note }], enabled }
    readonly property bool isOn: panel.isOn(type)
    readonly property var place: panel.plan.tiles[type] ?? null
    readonly property bool used: place?.used ?? false
    readonly property bool wide: (place?.size ?? 1) > 1
    readonly property bool opened: panel.openType === type && !panel.editing
    readonly property bool lifted: panel.held === type && panel.dragging
    readonly property bool hasDetails: (info.details?.length ?? 0) > 0
    readonly property real cell: panel.cellHeight
    readonly property string state2: info.command ? info.status ?? Theme.tr("Оберіть дію") : opened ? Theme.tr("Оберіть зі списку") : isOn ? panel.choiceOf(type) || info.status || Theme.tr("Увімкнено") : Theme.tr("Вимкнено")

    // Movement. SQuickPanel has the clock and sees to it that no tile lies over another
    property var free: [0, 0, 0, 0] // x, y, width, height on the springs, before the neighbours have cut it
    property var speed: [0, 0, 0, 0]
    property var aim: []
    property var home: null // The place it comes from
    property bool leaving: false // On the way to another line: it melts at the old place and wells up at the new one
    property var drop: [100, 0] // How much of it there is, %, and the speed
    property real squeeze: 1 // How much of it is seen: melting, or pushed by an edge
    readonly property real legible: Motion.smooth(0.72, 0.97, squeeze)
    readonly property bool gripped: grip.pressed
    readonly property bool loose: lifted || thrown // In the hand or in flight: above the others
    readonly property bool tall: free[3] > cell + 1
    property bool thrown: false
    property bool placed: false
    readonly property real unfold: Motion.clamp((width - panel.cellWidth) / Math.max(1, panel.cellWidth + panel.spacing), 0, 1) // One cell to two
    Component.onCompleted: panel.replan()
    onPlaceChanged: if (!placed) panel.replan()
    function show(r: var): void { x = r[0]; y = r[1]; width = r[2]; height = r[3]; }
    function snap(p: var): void {
        placed = true; leaving = false; thrown = false; drop = [100, 0]; speed = [0, 0, 0, 0]; squeeze = 1;
        home = p; free = [lifted ? x : p.x, lifted ? y : p.y, gripped ? width : p.w, p.h]; aim = free.slice();
        show(free);
    }
    function step(time: real): bool { // One frame, true while it moves
        const p = panel.plan.tiles[type];
        if (!p) return false;
        const n = free.slice(), v = speed.slice(), a = aim.slice(), to = leaving ? home : p, m = [drop[0]], mv = [drop[1]];
        if (lifted) { n[0] = a[0] = x; n[1] = a[1] = y; }
        if (gripped) n[2] = a[2] = width;
        const goal = [lifted ? x : to.x, lifted ? y : to.y, gripped ? width : to.w, to.h], s = Motion.spring(Theme, 0.4, thrown ? 0.76 : 0.92), lag = thrown ? 0 : 0.04 * Theme.springPace;
        let moving = Motion.chase(n, v, a, goal, goal.map(() => s[0]), goal.map(() => s[1]), goal.map(() => lag), time);
        const melt = leaving ? Motion.spring(Theme, 0.2, 1) : Motion.spring(Theme, 0.36, 0.95);
        moving = Motion.run(m, mv, [leaving ? 0 : 100], [melt[0]], [melt[1]], time) || moving;
        if (leaving && m[0] < 6) { leaving = false; home = p; free = [p.x, p.y, p.w, p.h]; aim = free.slice(); speed = [0, 0, 0, 0]; drop = [6, 0]; return true; }
        if (!gripped && !loose) n[2] = Math.min(n[2], Math.max(p.w, panel.canvas.width - n[0])); // Swings, but not out of the grid
        free = n; speed = v; aim = a; drop = [m[0], mv[0]];
        if (!moving) thrown = false;
        return moving || leaving;
    }
    z: lifted ? 5 : thrown ? 4 : opened ? 3 : panel.flowing ? 2 : 1
    scale: lifted ? 1.06 : 1
    Behavior on scale { SSpring { response: 0.28; dampingFraction: 0.7; epsilon: 0.001 } }
    opacity: used || panel.editing ? info.enabled === false && !panel.editing ? Theme.disabledOpacity * melted : melted : 0
    readonly property real melted: Math.max(0.01, Motion.smooth(0.1, 0.6, squeeze)) // Not 0: hidden it would lose the focus
    visible: opacity > 0
    Behavior on opacity { enabled: root.squeeze === 1; NumberAnimation { duration: Theme.duration(160) } }

    enabled: info.enabled !== false || panel.editing
    label: info.name ?? ""
    role: info.command ? Accessible.ButtonMenu : Accessible.CheckBox
    Accessible.checkable: !info.command
    Accessible.checked: isOn
    Accessible.description: panel.editing ? used ? Theme.tr("Стрілки пересувають, Enter міняє розмір, Delete прибирає") : Theme.tr("Enter додає") : state2
    plate: body
    intent: info.intent ?? ""
    preventStealing: true
    property bool heldLong: false
    onPressed: { heldLong = false; start = Qt.point(pressPoint.x, pressPoint.y); if (hasDetails && !keyDown && !opened) long.restart(); }
    onReleased: long.stop()
    onInReachChanged: if (!inReach) long.stop()
    onClicked: {
        if (panel.editing) { panel.edit(type); return; }
        if (heldLong) return;
        if (onArrow || info.command || opened && start.y < cell && start.x > cell && !byKeyboard) { panel.toggleDetails(type); return; }
        panel.setOn(type, !isOn);
    }
    property point start // Of the press: a pull that ends on the arrow does not mean the arrow
    readonly property bool onArrow: !byKeyboard && arrow.visible && start.x > width - 34 && start.y < cell
    Timer { id: long; interval: 420; onTriggered: { root.heldLong = true; root.panel.toggleDetails(root.type); } }
    Keys.onPressed: event => {
        const by = event.key === Qt.Key_Left || event.key === Qt.Key_Up ? -1 : event.key === Qt.Key_Right || event.key === Qt.Key_Down ? 1 : 0;
        if (panel.editing) {
            if (by) panel.moveBy(type, by);
            else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) panel.remove(type);
            else if (event.key === Qt.Key_Escape) panel.editing = false;
            else return;
        } else if (event.key === Qt.Key_Down && hasDetails && !opened) panel.toggleDetails(type);
        else if (event.key === Qt.Key_Down && opened) rows.itemAt(0)?.forceActiveFocus(Qt.TabFocusReason);
        else if (event.key === Qt.Key_Escape && opened) panel.toggleDetails(type);
        else if (by) panel.focusNext(type, by);
        else return;
        event.accepted = true;
    }

    Rectangle {
        id: body
        anchors.fill: parent
        radius: Math.min(root.cell / 2, height / 2, width / 2)
        // The panel under it is bright already, so the color of an action is thinner than on a button
        color: root.lifted ? Theme.raisedBg : root.down && !root.opened ? root.tells ? Qt.alpha(root.pressColor, root.pressFill("transparent").a * 0.6) : Theme.fillPressed : root.hovered ? Theme.fillHover : Theme.fill
        border.width: Theme.increaseContrast ? 1 : 0; border.color: Theme.controlBorder
        Behavior on color { enabled: !root.down; SFade {} }
        SGlassRim { strength: Theme.dark ? 0.3 : 0.5 }
        SFocusRing { shown: root.focusVisible }
    }
    Rectangle {
        id: badge
        readonly property real inset: 6
        x: Motion.mix((Math.min(root.panel.cellWidth, root.width) - width * scale) / 2, inset * scale, root.unfold); y: inset * scale
        width: root.cell - inset * 2; height: width; radius: width / 2
        transformOrigin: Item.TopLeft; scale: Math.min(1, root.height / root.cell, root.width / root.cell)
        color: root.isOn ? Theme.accent : Theme.fill
        Behavior on color { SFade {} }
        SGlassRim { visible: root.isOn && !Theme.increaseContrast; strength: 0.5 }
        SIcon {
            anchors.centerIn: parent
            name: root.info.icon ?? ""; size: 22; filled: root.isOn
            color: root.isOn ? Theme.accentInk : Theme.label
            scale: root.down && !root.opened ? 0.9 : 1
            Behavior on scale { SSpring { response: 0.25; dampingFraction: 0.5; epsilon: 0.001 } }
        }
    }
    Column {
        x: root.cell + 2; width: Math.max(0, root.width - x - (arrow.visible ? 30 : 12))
        y: (root.cell - height) / 2
        opacity: Math.max(0, root.unfold * 2 - 1) * root.legible
        visible: opacity > 0
        SText { width: parent.width; text: root.info.name ?? ""; emphasized: true; elide: Text.ElideRight }
        SText { width: parent.width; text: root.state2; style: "subheadline"; level: "secondary"; elide: Text.ElideRight }
    }
    SIcon {
        id: arrow
        visible: root.hasDetails && root.unfold > 0.9 && !root.panel.editing
        x: root.width - width - 10; y: (root.cell - height) / 2
        name: "chevron_right"; size: 18; opacity: root.legible; color: root.hovered && root.pressPoint.x > root.width - 34 ? Theme.label : Theme.label2
        rotation: root.opened ? 90 : 0
        Behavior on rotation { SSpring { response: 0.35; dampingFraction: 0.7 } }
    }
    Item { // Details
        x: 8; y: root.cell; width: root.width - 16; height: Math.max(0, root.height - root.cell - 8)
        clip: true
        visible: root.hasDetails && height > 1
        opacity: Motion.clamp(height / Math.max(1, root.panel.detailHeight(root.type) - 8), 0, 1) * root.legible
        Column {
            width: parent.width
            Repeater {
                id: rows
                model: root.opened || root.height > root.cell + 4 ? root.info.details?.length ?? 0 : 0
                SControl {
                    id: row
                    required property int index
                    readonly property var detail: root.info.details[index]
                    readonly property bool chosen: root.isOn && root.panel.choiceOf(root.type) === detail.text
                    width: parent?.width ?? 0; height: root.panel.rowHeight
                    label: detail.text; intent: Theme.intentOfItem(detail); role: Accessible.RadioButton
                    Accessible.checked: chosen
                    onClicked: if (root.info.command) root.panel.command(root.type, detail.text); else root.panel.pick(root.type, detail.text)
                    Keys.onDownPressed: rows.itemAt(index + 1)?.forceActiveFocus(Qt.TabFocusReason)
                    Keys.onUpPressed: (rows.itemAt(index - 1) ?? root).forceActiveFocus(Qt.TabFocusReason)
                    Keys.onEscapePressed: { root.forceActiveFocus(Qt.TabFocusReason); root.panel.toggleDetails(root.type); }
                    plate: Rectangle { parent: row; property bool liquidApart: true; anchors.fill: parent; anchors.margins: 1; radius: height / 2; color: row.down ? row.pressFill(Theme.fillPressed) : row.hovered ? Theme.fill : "transparent"; SFocusRing { shown: row.focusVisible; gap: -3 } }
                    SIcon { x: 10; anchors.verticalCenter: parent.verticalCenter; name: row.detail.icon ?? ""; size: 17; color: row.chosen ? Theme.accent : Theme.label2 }
                    SText { x: 38; width: row.width - x - 60; anchors.verticalCenter: parent.verticalCenter; text: row.detail.text; elide: Text.ElideRight; emphasized: row.chosen }
                    SText { visible: !row.chosen; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: row.detail.note ?? ""; style: "subheadline"; level: "secondary" }
                    SIcon { visible: row.chosen; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } name: "check"; size: 17; weight: 600; color: Theme.accent }
                }
            }
        }
    }

    // Editing
    MouseArea {
        id: mover
        property point grabbed
        property point from
        property var trail: [] // The last moments: time, x, y
        visible: root.panel.editing
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: root.lifted ? Qt.ClosedHandCursor : root.used ? Qt.OpenHandCursor : Qt.PointingHandCursor
        function limited(v: real, size: real, full: real): real { const over = v < 0 ? v : Math.max(0, v + size - full); return over === 0 ? v : v - over + Motion.rubber(over, 30); }
        onPressed: event => { from = mapToItem(root.parent, event.x, event.y); grabbed = Qt.point(from.x - root.x, from.y - root.y); }
        onPositionChanged: event => {
            if (!pressed) return;
            const at = mapToItem(root.parent, event.x, event.y);
            if (!root.lifted) {
                if (root.panel.held !== "" || Math.hypot(at.x - from.x, at.y - from.y) < 5) return;
                trail = [];
                root.panel.hold(root.type, true);
            }
            const time = Date.now();
            trail = trail.filter(m => time - m[0] < 80).concat([[time, at.x, at.y]]);
            root.x = limited(at.x - grabbed.x, root.width, root.parent.width);
            root.y = limited(at.y - grabbed.y, root.height, root.parent.height);
            root.panel.dragTo(root.x + root.width / 2, root.y + root.height / 2);
        }
        onReleased: {
            if (!root.lifted) { root.panel.edit(root.type); return; }
            const a = trail[0], b = trail[trail.length - 1], time = (b[0] - a[0]) / 1000, still = time <= 0 || Date.now() - b[0] > 60;
            const vx = still ? 0 : (b[1] - a[1]) / time, vy = still ? 0 : (b[2] - a[2]) / time;
            if (!still) root.panel.dragTo(root.x + root.width / 2 + vx * 0.06, root.y + root.height / 2 + vy * 0.06); // A flick carries it further
            root.thrown = true;
            root.panel.drop();
            root.speed = [vx, vy, 0, 0];
            root.panel.launch(root);
        }
        onCanceled: { root.panel.cancel(); root.panel.replan(); }
    }
    MouseArea { // Right edge: one cell or two
        id: grip
        property real startX
        property real startWidth
        property bool moved
        visible: root.panel.editing && root.used && !root.lifted
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: 18
        preventStealing: true
        cursorShape: Qt.SizeHorCursor
        onPressed: event => { startX = mapToItem(root.parent, event.x, 0).x; startWidth = root.width; moved = false; root.panel.hold(root.type, false); }
        onPositionChanged: event => {
            if (!pressed) return;
            const shift = mapToItem(root.parent, event.x, 0).x - startX, one = root.panel.cellWidth, two = one * 2 + root.panel.spacing;
            if (Math.abs(shift) > 3) moved = true;
            if (!moved) return;
            const wanted = startWidth + shift, over = wanted < one ? wanted - one : Math.max(0, wanted - two);
            root.width = wanted - over + Motion.rubber(over, 14);
            root.panel.resizeDraft(root.type, wanted > (one + two) / 2 ? 2 : 1);
            root.panel.wake();
        }
        onReleased: { if (!moved) root.panel.resizeDraft(root.type, root.wide ? 1 : 2); root.panel.drop(); Qt.callLater(root.panel.replan); }
        onCanceled: { root.panel.cancel(); Qt.callLater(root.panel.replan); }
        Rectangle { anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } width: 4; height: 18; radius: 2; color: grip.pressed ? Theme.accent : Theme.label3 }
    }
    MouseArea { // Out of the panel, or a sign that a click adds it
        id: out
        readonly property bool told: pressed && Theme.actionColors
        visible: root.panel.editing && !root.lifted
        enabled: root.used
        x: -7; y: -7; width: 28; height: 28
        onClicked: root.panel.remove(root.type)
        Rectangle {
            anchors.centerIn: parent
            width: 18; height: 18; radius: 9
            color: !root.used ? Theme.accent : out.told ? Theme.destructive : Theme.raisedBg
            border.width: root.used ? 1 : 0; border.color: Theme.controlBorder
            SIcon { anchors.centerIn: parent; name: root.used ? "remove" : "add"; size: 14; color: !root.used ? Theme.accentInk : out.told ? Theme.onColor(Theme.destructive) : Theme.label }
        }
    }
    SText { // Of a tile that is not in use
        visible: opacity > 0
        opacity: root.panel.editing && !root.used && !root.lifted ? 1 : 0
        anchors { top: parent.bottom; topMargin: 2 }
        x: -3; width: parent.width + 6
        horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
        text: root.info.name ?? ""; style: "caption"; level: "secondary"
        Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
    }
}
