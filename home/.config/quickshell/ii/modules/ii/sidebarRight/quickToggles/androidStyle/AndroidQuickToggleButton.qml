import QtQuick
import qs.kit
import qs.services
import qs.modules.common.models.quickToggles

/**
 * A tile of AndroidQuickPanel. One cell: the whole tile is an icon button. Two cells: icon in a circle, name and state.
 * A click switches it; on a wide tile that has a menu the body opens the menu and the icon switches. A long press or the right
 * button opens the menu of every tile. It flies to its `place` on springs that keep their speed.
 */
SControl {
    id: root

    // Given by the panel
    required property var panel // AndroidQuickPanel
    required property string type
    readonly property var place: panel.plan.tiles[type] ?? null // Where it belongs, see AndroidQuickPanel.arrange
    readonly property int cellSize: place?.size ?? 1
    readonly property bool expandedSize: cellSize > 1
    readonly property bool used: place?.used ?? false
    readonly property bool lifted: panel.dragging && panel.held === type
    readonly property real baseCellHeight: panel.baseCellHeight

    signal openMenu()

    // Declared in specific toggles
    property QuickToggleModel toggleModel
    property string name: toggleModel?.name ?? ""
    property string statusText: (toggleModel?.hasStatusText) ? (toggleModel?.statusText || (toggled ? Translation.tr("On") : Translation.tr("Off"))) : ""
    property string tooltipText: toggleModel?.tooltipText ?? ""
    property string buttonIcon: toggleModel?.icon ?? "close"
    property bool available: toggleModel?.available ?? true
    property bool toggled: toggleModel?.toggled ?? false
    property var mainAction: toggleModel?.mainAction ?? null
    property var altAction: toggleModel?.hasMenu ? (() => root.openMenu()) : (toggleModel?.altAction ?? null)
    property bool bodyOpensMenu: true // Expanded: the body opens the menu and only the icon toggles

    readonly property bool editMode: panel.editMode
    readonly property bool split: expandedSize && altAction !== null && !editMode // The icon is a button of its own
    readonly property real inset: 6
    readonly property bool lit: toggled && available

    // Flies to its place on springs. They keep their speed when the place changes on the way.
    property real tileWidth: 0
    property var speed: [0, 0, 0] // x, y, width
    property bool thrown: false // Let go of a moment ago: a little bounce
    property bool resizing: false
    readonly property real expansion: Math.max(0, Math.min(1, (tileWidth - panel.baseCellWidth) / (panel.baseCellWidth + panel.spacing))) // 0: a cell, 1: two
    onPlaceChanged: settle()
    function settle(): void {
        if (!place) return;
        if (!clock.running && (!panel.editMode || opacity === 0) || Theme.reduceMotion) snap();
        else clock.running = true;
    }
    function snap(): void {
        speed = [0, 0, 0];
        if (!lifted) {
            x = place.x;
            y = place.y;
        }
        if (!resizing) tileWidth = place.width;
    }
    FrameAnimation {
        id: clock
        onTriggered: {
            if (!root.place) return;
            const goal = [root.place.x, root.place.y, root.place.width], now = [root.x, root.y, root.tileWidth], speed = root.speed.slice();
            const fixed = [root.lifted, root.lifted, root.resizing]; // Follow the pointer
            const total = Math.min(frameTime, 0.05) / Theme.slow, steps = Math.max(1, Math.ceil(total / 0.006)), dt = total / steps;
            let moving = false;
            for (let i = 0; i < 3; i++) {
                if (fixed[i]) {
                    speed[i] = 0;
                    continue;
                }
                const stiffness = root.thrown && i < 2 ? 250 : 320, damping = root.thrown && i < 2 ? 25 : 36;
                for (let s = 0; s < steps; s++) {
                    speed[i] += ((goal[i] - now[i]) * stiffness - speed[i] * damping) * dt;
                    now[i] += speed[i] * dt;
                }
                if (Math.abs(goal[i] - now[i]) > 0.1 || Math.abs(speed[i]) > 2) moving = true;
                else {
                    now[i] = goal[i];
                    speed[i] = 0;
                }
            }
            root.speed = speed;
            root.x = now[0];
            root.y = now[1];
            root.tileWidth = now[2];
            if (!moving) root.thrown = false;
            running = moving;
        }
    }

    width: tileWidth
    height: baseCellHeight
    z: lifted ? 3 : thrown ? 2 : clock.running ? 1 : 0
    scale: lifted ? 1.06 : 1
    Behavior on scale { SSpring { response: 0.28; dampingFraction: 0.7; epsilon: 0.001 } }

    property bool shown: false
    opacity: !shown || (!used && !editMode) ? 0 : available || editMode ? 1 : Theme.disabledOpacity
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
    Component.onCompleted: {
        settle();
        shown = true;
    }

    enabled: available || editMode
    label: name
    role: Accessible.CheckBox
    Accessible.checkable: true
    Accessible.checked: toggled
    Accessible.description: !editMode ? statusText : used ? Translation.tr("Arrow keys move the tile. Enter changes its size. Delete removes it.") : Translation.tr("Enter adds the tile")
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    preventStealing: true
    plate: body
    property bool heldLong: false // The press has opened the menu, its end is not a click
    readonly property bool pressing: down && !heldLong
    function openAbove(): void { // The necks of a press lie over the whole window, so nothing of it may fade out over the menu
        SLiquid.slotOf(root)?.detach();
        altAction();
    }
    onPressed: {
        heldLong = false;
        if (altAction && !editMode && !keyDown) longPress.restart();
    }
    onReleased: longPress.stop()
    onInReachChanged: if (!inReach) longPress.stop()
    Timer {
        id: longPress
        interval: 420
        onTriggered: {
            if (!root.down) return;
            root.heldLong = true;
            root.openAbove();
        }
    }
    onClicked: {
        if (heldLong) heldLong = false;
        else if (editMode) editDefault(); // From the keyboard, the pointer is taken by the edit layer
        else if (split && bodyOpensMenu) openAbove();
        else mainAction();
    }
    onRightClicked: if (altAction && !editMode) openAbove()
    Keys.onMenuPressed: if (altAction && !editMode) openAbove()

    function editDefault(): void {
        if (used) panel.resize(type, 3 - cellSize);
        else panel.add(type);
    }
    Keys.onPressed: event => {
        const step = event.key === Qt.Key_Left || event.key === Qt.Key_Up ? -1 : event.key === Qt.Key_Right || event.key === Qt.Key_Down ? 1 : 0;
        if (!editMode) {
            if (!step) return;
            panel.focusNext(type, step);
        } else if (step) panel.moveBy(type, step);
        else if ((event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) && used) panel.remove(type);
        else return;
        event.accepted = true;
    }

    Rectangle {
        id: body
        readonly property color plain: root.lifted ? Theme.raisedBg : root.pressing ? Theme.fillPressed : root.hovered ? Theme.fillHover : Theme.fill
        readonly property color lit: Theme.mix(Theme.accent, Theme.label, root.pressing ? 0.2 : root.hovered ? 0.08 : 0)
        anchors.fill: parent
        radius: Math.min(width, height) / 2
        color: root.lit ? Theme.mix(lit, plain, root.expansion) : plain // One cell is lit as a whole, on two only the circle is
        border { width: Theme.increaseContrast ? 1 : 0; color: Theme.controlBorder }
        Behavior on color { enabled: !root.pressing && !clock.running && !root.resizing; SFade {} }
        SGlassRim { strength: Theme.dark ? 0.3 : 0.5 }
        SFocusRing { shown: root.focusVisible }
    }

    SControl {
        id: badge
        x: root.inset * root.expansion + (root.panel.baseCellWidth - width) / 2 * (1 - root.expansion)
        y: root.inset
        width: root.height - root.inset * 2
        height: width
        enabled: root.enabled && root.split && root.bodyOpensMenu // Otherwise the press and the hover belong to the tile
        opacity: 1
        label: `${root.name}: ${root.statusText}`
        role: Accessible.CheckBox
        Accessible.checkable: true
        Accessible.checked: root.toggled
        Accessible.ignored: !enabled
        onClicked: root.mainAction()
        plate: Rectangle {
            parent: badge
            anchors.fill: parent
            radius: width / 2
            opacity: root.expansion // On one cell the tile itself is the button
            visible: opacity > 0
            color: {
                const base = root.lit ? Theme.accent : Theme.fill;
                return badge.down ? Theme.mix(base, Theme.label, 0.2) : badge.hovered ? Theme.mix(base, Theme.label, 0.08) : base;
            }
            Behavior on color { enabled: !badge.down; SFade {} }
            SGlassRim { visible: root.toggled && !Theme.increaseContrast; strength: 0.5 }
            SFocusRing { shown: badge.focusVisible }
        }
        SSymbolEffect {
            anchors.centerIn: parent
            name: root.buttonIcon
            size: Math.round(26 - 4 * root.expansion)
            filled: root.toggled
            color: root.lit ? Theme.accentInk : Theme.label
        }
    }

    Loader {
        x: root.height + 2
        width: Math.max(0, root.width - x - 12)
        anchors.verticalCenter: parent.verticalCenter
        active: root.expansion > 0.05
        opacity: Math.max(0, root.expansion * 2 - 1)
        sourceComponent: Column {
            SText { width: parent.width; text: root.name; emphasized: true; elide: Text.ElideRight }
            SText { visible: text !== ""; width: parent.width; text: root.statusText; style: "subheadline"; level: "secondary"; elide: Text.ElideRight }
        }
    }

    Loader { // Only a tile under the pointer needs it
        active: root.hovered && root.tooltipText !== "" && !root.editMode
        sourceComponent: SHelpTag { target: root; text: root.tooltipText }
    }
    Loader {
        anchors.fill: parent
        active: root.panel.editProgress > 0
        sourceComponent: AndroidTileEditor { tile: root }
    }
}
