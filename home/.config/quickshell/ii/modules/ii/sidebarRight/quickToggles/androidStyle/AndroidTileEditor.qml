import QtQuick
import qs.kit
import qs.services

/** What a tile has only while the panel is edited: it is dragged, resized at the right edge, removed or added. */
Item {
    id: root
    required property var tile // AndroidQuickToggleButton
    readonly property var panel: tile.panel
    visible: tile.editMode

    MouseArea { // Drags the tile. A click adds one that is not in use yet.
        id: mover
        property point grabbed // Pointer in the tile
        property point pressedAt
        property var trail: [] // The last moments of the movement: [time, x, y]
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: root.tile.lifted ? Qt.ClosedHandCursor : root.tile.used ? Qt.OpenHandCursor : Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        // At the edges of the panel the tile holds back
        function limited(value: real, size: real, full: real): real {
            const over = value < 0 ? value : Math.max(0, value + size - full);
            return over === 0 ? value : value - over + over * 30 / (30 + Math.abs(over));
        }
        function centerAt(x: real, y: real): point {
            return Qt.point(x + root.tile.width / 2, y + root.tile.height / 2);
        }
        onPressed: event => {
            if (event.button === Qt.RightButton) {
                if (root.tile.used) root.tile.editDefault();
                return;
            }
            pressedAt = mapToItem(root.panel.canvas, event.x, event.y);
            grabbed = Qt.point(pressedAt.x - root.tile.x, pressedAt.y - root.tile.y);
        }
        onPositionChanged: event => {
            if (!(pressedButtons & Qt.LeftButton)) return;
            const at = mapToItem(root.panel.canvas, event.x, event.y);
            if (!root.tile.lifted) {
                if (root.panel.held || Math.hypot(at.x - pressedAt.x, at.y - pressedAt.y) < 5) return;
                trail = [];
                root.panel.hold(root.tile.type, true);
            }
            const time = Date.now();
            trail = [...trail.filter(moment => time - moment[0] < 80), [time, at.x, at.y]];
            root.tile.x = limited(at.x - grabbed.x, root.tile.width, root.panel.canvas.width);
            root.tile.y = limited(at.y - grabbed.y, root.tile.height, root.panel.canvas.height);
            root.panel.dragTo(centerAt(root.tile.x, root.tile.y));
        }
        onReleased: event => {
            if (event.button !== Qt.LeftButton) return;
            if (!root.tile.lifted) {
                if (!root.tile.used && containsMouse) root.panel.add(root.tile.type);
                return;
            }
            const first = trail[0], last = trail[trail.length - 1], time = (last[0] - first[0]) / 1000;
            const still = time <= 0 || Date.now() - last[0] > 60;
            const vx = still ? 0 : (last[1] - first[1]) / time, vy = still ? 0 : (last[2] - first[2]) / time;
            if (!still) root.panel.dragTo(centerAt(root.tile.x + vx * 0.06, root.tile.y + vy * 0.06)); // A flick carries it further
            root.tile.thrown = true;
            root.panel.drop();
            root.tile.speed = [vx, vy, root.tile.speed[2]];
            root.tile.settle();
        }
        onCanceled: {
            if (!root.tile.lifted) return;
            root.panel.cancel();
            root.tile.settle();
        }
    }

    MouseArea { // Grip on the right edge: one cell or two
        id: grip
        property real startWidth
        property real startX
        property bool moved: false
        visible: root.tile.used && !root.tile.lifted && root.panel.columns > 1
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: 24
        preventStealing: true
        cursorShape: Qt.SizeHorCursor
        onPressed: event => {
            if (root.panel.held !== "") { // Another pointer has a tile: two at once would cancel each other
                event.accepted = false;
                return;
            }
            startX = mapToItem(root.panel.canvas, event.x, 0).x;
            startWidth = root.tile.tileWidth;
            moved = false;
            root.tile.resizing = true;
            root.panel.hold(root.tile.type, false);
        }
        onPositionChanged: event => {
            if (!pressed) return;
            const shift = mapToItem(root.panel.canvas, event.x, 0).x - startX, one = root.panel.baseCellWidth, two = one * 2 + root.panel.spacing;
            if (Math.abs(shift) > 3) moved = true;
            if (!moved) return;
            const wanted = startWidth + shift, over = wanted < one ? wanted - one : Math.max(0, wanted - two);
            root.tile.tileWidth = wanted - over + over * 14 / (14 + Math.abs(over));
            const size = wanted > (one + two) / 2 ? 2 : 1;
            if (size !== root.tile.cellSize) root.panel.draft = root.panel.resized(root.tile.type, size);
        }
        onReleased: {
            root.tile.resizing = false;
            if (!moved) root.panel.draft = root.panel.resized(root.tile.type, 3 - root.tile.cellSize);
            root.panel.drop();
            Qt.callLater(root.tile.settle);
        }
        onCanceled: {
            root.tile.resizing = false;
            root.panel.cancel();
            Qt.callLater(root.tile.settle);
        }
        Rectangle {
            anchors { right: parent.right; rightMargin: root.tile.inset; verticalCenter: parent.verticalCenter }
            width: 4
            height: 18
            radius: width / 2
            color: grip.pressed ? Theme.accent : Theme.label3
        }
    }

    SControl { // Removes the tile, or shows that a click adds it
        id: badge
        visible: !root.tile.lifted
        enabled: root.tile.used
        opacity: 1
        intent: "destructive"
        focusable: false // Delete does the same from the keyboard
        x: -6
        y: -6
        width: 28
        height: 28
        label: Translation.tr("Remove %1").arg(root.tile.name)
        onClicked: root.panel.remove(root.tile.type)
        plate: Rectangle {
            parent: badge
            anchors { fill: parent; margins: 5 }
            radius: width / 2
            color: !root.tile.used ? Theme.accent : badge.down ? Qt.tint(Theme.raisedBg, badge.pressFill(Theme.fillPressed)) : badge.hovered ? Theme.mix(Theme.raisedBg, Theme.label, 0.1) : Theme.raisedBg
            border { width: root.tile.used ? 1 : 0; color: Theme.controlBorder }
        }
        SIcon {
            anchors.centerIn: parent
            name: root.tile.used ? "remove" : "add"
            size: 14
            color: root.tile.used ? Theme.label : Theme.accentInk
        }
    }
    SText { // Name of a tile that is not in use
        visible: !root.tile.used && !root.tile.lifted
        anchors { top: parent.bottom; topMargin: 2 }
        x: -3
        width: parent.width + 6
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: root.tile.name
        style: "caption"
        level: "secondary"
    }
}
