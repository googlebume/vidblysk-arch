import QtQuick

/** .pickerStyle(.segmented). The selection flows and bends the labels it goes under; it can be dragged. Equal widths. */
SControl {
    id: root
    required property SPicker picker
    readonly property int count: picker.items.length
    readonly property bool roomy: picker.design === "glass" && !picker.multiple
    readonly property bool glassy: roomy && picker.backdrop !== null && Theme.liquidGlass
    readonly property bool overPicture: picker.design === "glass" && picker.backdrop !== null && !glassy // Contrast or no transparency: the picture must not show through
    readonly property alias liquidTrack: liquidTrack.item
    readonly property real inset: roomy ? 3 : 2
    readonly property real cell: count ? (width - inset * 2) / count : 0
    readonly property int current: picker.currentIndex
    readonly property real corner: roomy ? height / 2 : Math.min(m.radius, height / 2)
    readonly property real place: inset + (grip.dragging ? dragX : Math.max(0, current) * cell) // Of the selection
    property int cursor: Math.max(0, current) // Where the keyboard is, for many selections
    property int pressedIndex: -1
    property real dragX: 0
    intent: pressedIndex >= 0 && !picker.has(pressedIndex) ? picker.items[pressedIndex]?.intent ?? "" : ""
    property real widest: 0

    function measure(): void {
        let w = 0;
        for (let i = 0; i < labels.count; i++) w = Math.max(w, labels.itemAt(i)?.implicitWidth ?? 0);
        widest = w;
    }
    function indexAt(x: real): int { return Math.max(0, Math.min(count - 1, Math.floor((x - inset) / cell))); }
    function nearest(x: real): int { // Enabled one next to the lens
        let best = current;
        for (let i = 0; i < count; i++) if (picker.items[i].enabled && Math.abs(inset + i * cell - x) < Math.abs(inset + best * cell - x)) best = i;
        return best;
    }
    function go(index: int): void {
        byKeyboard = true;
        if (index < 0) return;
        if (picker.multiple) { cursor = index; return; }
        picker.pick(index);
    }
    Component.onCompleted: { measure(); selection.snap(); } // At once, not a frame later
    controlSize: picker.controlSize
    focusOnPress: picker.focusOnPress
    tint: picker.tint
    label: picker.text
    role: Accessible.PageTabList
    opacity: 1 // The picker dims itself
    // In a Flow it does not grow past the edge: the labels are cut instead
    readonly property real room: picker.parent instanceof Flow && !picker.titled ? picker.parent.width : Infinity
    implicitWidth: Math.min(Math.ceil(widest) * count + inset * 2, room)
    implicitHeight: Math.round(m.height * (roomy ? 1.3 : 1))
    Keys.onRightPressed: go(picker.next(picker.multiple ? cursor : current, 1))
    Keys.onLeftPressed: go(picker.next(picker.multiple ? cursor : current < 0 ? count : current, -1))
    onClicked: if (byKeyboard && picker.multiple) picker.pick(cursor)
    onWidthChanged: Qt.callLater(selection.snap) // A change of size does not flow
    function rubber(distance: real): real { return Math.sign(distance) * 6 * (1 - Math.exp(-Math.abs(distance) / 40)); }

    component Labels: Repeater {
        model: root.picker.items
        Item {
            id: cellItem
            required property var modelData
            required property int index
            readonly property bool on: root.picker.has(index)
            readonly property color ink: modelData.color ?? Theme.label
            x: root.inset + index * root.cell
            width: root.cell
            height: root.height
            readonly property bool both: modelData.icon !== "" && modelData.text !== ""
            implicitWidth: (glyph.visible ? glyph.implicitWidth : 0) + (both ? row.spacing : 0) + (caption.visible ? Math.ceil(caption.implicitWidth) : 0) + root.m.padding * 2 // Of the whole text: the row is as narrow as the cut one
            opacity: !modelData.enabled ? Theme.disabledOpacity : 1
            Accessible.role: Accessible.PageTab
            Accessible.name: modelData.text || modelData.icon
            Accessible.selected: on
            Accessible.onPressAction: root.picker.pick(index)
            onImplicitWidthChanged: Qt.callLater(root.measure)
            Row {
                id: row
                anchors.centerIn: parent
                spacing: root.m.gap
                SIcon { id: glyph; visible: cellItem.modelData.icon !== ""; name: cellItem.modelData.icon; size: root.m.icon; filled: cellItem.on; color: cellItem.ink; anchors.verticalCenter: parent.verticalCenter }
                SText {
                    id: caption
                    visible: cellItem.modelData.text !== ""
                    text: cellItem.modelData.text
                    width: Math.min(implicitWidth, Math.max(10, root.cell - 8 - (cellItem.modelData.icon ? root.m.icon + root.m.gap : 0)))
                    elide: Text.ElideRight
                    font.pixelSize: root.m.font
                    font.weight: 500 // The same for all: a bold one would be wider
                    color: cellItem.ink
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }

    SHull { // The selection never leaves it: where it is pulled out, the track goes along with the gap they have at rest
        id: track
        readonly property rect box: Qt.rect(selection.x - root.inset, selection.y - root.inset, selection.width + root.inset * 2, selection.height + root.inset * 2)
        anchors.fill: parent
        visible: !root.glassy
        radius: root.corner
        color: root.overPicture ? Theme.overPicture(Theme.fill) : Theme.fill
        borderWidth: Theme.increaseContrast ? 1 : 0
        borderColor: Theme.controlBorder
        pulls: [selection.visible && Theme.liquid && !Theme.reduceMotion ? { box: box, radius: selection.radius + root.inset } : null, null]
    }
    Rectangle { anchors.fill: parent; radius: root.corner; color: "transparent"; SFocusRing { shown: root.focusVisible; targetRadius: root.corner } }
    Loader {
        id: liquidTrack
        active: root.glassy
        anchors.fill: parent
        sourceComponent: SLiquidTrack {
            kind: "picker"
            backdrop: root.picker.backdrop
            leadX: root.current < 0 ? 0 : root.cell / 2
            leadY: root.current < 0 ? 0 : root.height / 2 - root.inset
            target: root.place + root.cell / 2
            grabbed: grip.dragging
            held: grip.pressed && grip.onSelected
            over: root.rubber(grip.beyond)
            across: SLiquid.rubber(grip.aside, 9)
            milk: Theme.dark ? Qt.rgba(1, 1, 1, 0.3) : Qt.rgba(1, 1, 1, 0.8)
            paints: [milk]
            strength: 1
            clarity: 0.6 // The label under the finger stays readable
            light: Qt.point(grip.mouseX, grip.mouseY)
            glow: grip.pressed ? 1 : 0
            Behavior on glow { NumberAnimation { duration: Theme.duration(160) } }
        }
    }
    Repeater { // Between two segments that are not selected
        model: Math.max(0, root.count - 1)
        Rectangle {
            required property int index
            readonly property bool near: root.picker.multiple ? root.picker.has(index) || root.picker.has(index + 1) : root.current === index || root.current === index + 1
            x: root.inset + (index + 1) * root.cell
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: root.height * 0.5
            color: Theme.separator
            opacity: near ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
        }
    }
    Rectangle { // Under the pointer
        readonly property int index: root.pressedIndex >= 0 ? root.pressedIndex : root.hovered && !grip.pressed ? root.indexAt(root.pressPoint.x) : -1
        visible: index >= 0 && !root.picker.has(index) && (root.picker.items[index]?.enabled ?? false)
        x: root.inset + index * root.cell
        y: root.inset
        width: root.cell
        height: root.height - root.inset * 2
        radius: Theme.concentric(root.corner, root.inset)
        color: root.pressedIndex >= 0 ? root.pressFill(Theme.fillPressed) : Theme.fill2
    }
    Repeater { // Many selections: a plate for each, neighbours join
        model: root.picker.multiple ? root.count : 0
        Rectangle {
            required property int index
            readonly property bool on: root.picker.has(index)
            readonly property real r: Theme.concentric(root.corner, root.inset)
            readonly property bool joinsLeft: on && root.picker.has(index - 1)
            readonly property bool joinsRight: on && root.picker.has(index + 1)
            x: root.inset + index * root.cell
            y: root.inset
            width: root.cell
            height: root.height - root.inset * 2
            topLeftRadius: joinsLeft ? 0 : r
            bottomLeftRadius: topLeftRadius
            topRightRadius: joinsRight ? 0 : r
            bottomRightRadius: topRightRadius
            color: on ? Theme.selection : Qt.alpha(Theme.selection, 0)
            Behavior on color { SFade {} }
            Rectangle { visible: parent.joinsLeft; width: 1; height: parent.height; color: Qt.alpha(Theme.selectionInk, 0.3) }
            Rectangle { // The cursor of the keyboard
                anchors.fill: parent; anchors.margins: 2
                visible: root.focusVisible && root.cursor === parent.index
                radius: Math.max(2, parent.r - 2)
                color: "transparent"
                border.width: 2
                border.color: parent.on ? Theme.selectionInk : Theme.accent
            }
        }
    }
    SLiquidSelection {
        id: selection
        visible: !root.picker.multiple && root.current >= 0 && !root.glassy
        readonly property real aside: SLiquid.rubber(grip.aside, 9)
        target: Qt.rect(root.place + root.rubber(grip.beyond), root.inset + Math.min(0, aside), root.cell, root.height - root.inset * 2 + Math.abs(aside))
        held: grip.pressed && grip.onSelected
        labels: words
        rim: false
        radius: Theme.concentric(root.corner, root.inset)
        border.color: Theme.increaseContrast ? Theme.label : Qt.rgba(0, 0, 0, Theme.dark ? 0.2 : 0.08)
    }
    Item { id: words; anchors.fill: parent; Labels { id: labels; onItemAdded: Qt.callLater(root.measure); onItemRemoved: Qt.callLater(root.measure) } }
    MouseArea {
        id: grip
        cursorShape: root.picker.items[root.indexAt(root.pressPoint.x)]?.enabled === false ? Qt.ForbiddenCursor : Qt.PointingHandCursor
        property bool onSelected: false
        property bool dragging: false
        property real startX
        property real beyond: 0
        property real startY
        property real aside: 0 // px off the line
        anchors.fill: parent
        onPressed: event => {
            root.takeFocus();
            startX = event.x;
            startY = event.y;
            preventStealing = false;
            root.pressedIndex = root.indexAt(event.x);
            onSelected = !root.picker.multiple && root.pressedIndex === root.current;
        }
        onPositionChanged: event => {
            if (onSelected) {
                aside = event.y - startY;
                if (!dragging && Math.abs(event.x - startX) < 4) return;
                const wanted = root.current * root.cell + event.x - startX, held = Math.max(0, Math.min((root.count - 1) * root.cell, wanted));
                root.dragX = held;
                beyond = wanted - held;
                dragging = preventStealing = true;
            } else {
                const inside = event.x > -root.slack && event.x < width + root.slack && event.y > -root.slack && event.y < height + root.slack;
                root.pressedIndex = inside && root.indexAt(startX) === root.indexAt(event.x) ? root.indexAt(startX) : -1;
            }
        }
        onReleased: {
            const index = root.pressedIndex, was = dragging, at = root.dragX + root.inset;
            rest();
            if (was) return root.picker.pick(root.nearest(at));
            if (index < 0 || onSelected || !root.picker.items[index]?.enabled) return;
            root.cursor = index;
            root.picker.pick(index);
        }
        onCanceled: rest()
        function rest(): void { dragging = false; beyond = aside = 0; root.pressedIndex = -1; }
    }
}
