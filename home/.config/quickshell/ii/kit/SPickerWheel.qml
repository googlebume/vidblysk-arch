import QtQuick

/** .pickerStyle(.wheel): rows on a cylinder. Flicks with inertia, stops on a row; a click brings a row to the middle. */
FocusScope {
    id: root
    required property SPicker picker
    readonly property real row: picker.itemHeight > 0 ? picker.itemHeight : Math.round(picker.m.font * 2.1)
    readonly property real drum: row * 2.7 // Radius of the cylinder
    readonly property bool moving: list.moving || list.dragging || list.flicking || glide.running || spring.running || taking
    property bool keyboard: false
    property bool taking: false // A flick is being handed over to `glide`
    property bool own: false // The choice was made here
    property int goal: 0 // Where it rolls to
    implicitWidth: 160
    implicitHeight: Math.round(drum * 2 * 0.94)
    activeFocusOnTab: true
    onFocusChanged: if (focus && !press.pressed) keyboard = true
    onActiveFocusChanged: if (!activeFocus) keyboard = false
    Accessible.role: Accessible.SpinBox
    Accessible.name: `${picker.text} ${picker.items[picker.currentIndex]?.text ?? ""}`
    Accessible.focusable: true

    function place(index: int): real { return index * row - (height - row) / 2; }
    function middle(): int { return Math.max(0, Math.min(picker.items.length - 1, Math.round((list.contentY + (height - row) / 2) / row))); }
    function show(index: int): void { // Without movement
        if (index < 0) return;
        halt();
        list.contentY = place(index);
    }
    function take(index: int): void { own = true; picker.pick(index); own = false; }
    function halt(): void { glide.stop(); spring.stop(); }
    function roll(index: int): void {
        if (index < 0) return;
        list.cancelFlick();
        glide.stop();
        goal = index;
        spring.to = place(index);
        spring.restart();
    }
    function coast(index: int, speed: real): void { // Starts with the speed of the flick
        halt();
        goal = index;
        glide.to = place(index);
        glide.duration = Math.max(180, Math.min(1500, 3000 * Math.abs(glide.to - list.contentY) / Math.max(1, Math.abs(speed)))) * Theme.slow;
        glide.start();
    }
    function step(direction: int): void {
        const at = picker.next(glide.running || spring.running ? goal : middle(), direction);
        roll(at);
        take(at);
    }
    function rest(): void { // Stopped by itself: take the row, step over a disabled one
        if (moving) return;
        let at = middle();
        if (!picker.items[at]?.enabled) {
            const after = picker.next(at, 1), before = picker.next(at, -1);
            at = after !== at ? after : before;
        }
        if (Math.abs(place(at) - list.contentY) > 0.5) roll(at);
        take(at);
    }
    Keys.onUpPressed: { keyboard = true; step(-1); }
    Keys.onDownPressed: { keyboard = true; step(1); }
    Connections {
        target: root.picker
        function onSelectionChanged() { if (!root.own && !list.dragging) root.roll(root.picker.currentIndex); }
    }
    onHeightChanged: show(picker.currentIndex)
    onRowChanged: Qt.callLater(show, picker.currentIndex)
    Component.onCompleted: show(Math.max(0, picker.currentIndex))

    Rectangle { // The band under the chosen row
        y: (parent.height - height) / 2
        width: parent.width
        height: root.row + 2
        radius: Math.min(Theme.radius.control, height / 2)
        color: Theme.fill
        border.width: Theme.increaseContrast ? 1 : 0
        border.color: Theme.controlBorder
        SFocusRing { shown: root.activeFocus && root.keyboard }
    }
    Flickable {
        id: list
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: root.picker.items.length * root.row
        topMargin: (height - root.row) / 2
        bottomMargin: topMargin
        flickDeceleration: 3000
        maximumFlickVelocity: 3500
        boundsBehavior: Flickable.DragAndOvershootBounds
        onMovementEnded: root.rest()
        // The end of a flick is moved to a row, so that it stops there without a jerk
        onFlickStarted: {
            const v = verticalVelocity, away = v * Math.abs(v) / (2 * flickDeceleration);
            const last = root.place(root.picker.items.length - 1), end = contentY + away;
            if (end < root.place(0) || end > last) return; // Bounces by itself
            const at = Math.round((end + (height - root.row) / 2) / root.row);
            root.taking = true;
            cancelFlick();
            root.coast(at, v);
            root.taking = false;
        }
        Repeater {
            model: root.picker.items
            Item {
                id: line
                required property var modelData
                required property int index
                readonly property real away: (index * root.row - list.contentY + root.row / 2 - list.height / 2) // From the middle
                readonly property real angle: away / root.drum
                readonly property bool seen: Math.abs(angle) < 1.45
                y: index * root.row
                width: list.width
                height: root.row
                visible: seen
                opacity: (modelData.enabled ? 1 : Theme.disabledOpacity) * Math.pow(Math.max(0, Math.cos(angle)), 1.4) * (Math.abs(away) < root.row / 2 ? 1 : 0.75)
                transform: [
                    Scale { origin.x: line.width / 2; origin.y: root.row / 2; yScale: Math.max(0.01, Math.cos(line.angle)); xScale: 0.88 + 0.12 * Math.cos(line.angle) },
                    Translate { y: root.drum * Math.sin(Math.max(-1.57, Math.min(1.57, line.angle))) - line.away }
                ]
                Row {
                    anchors.centerIn: parent
                    spacing: root.picker.m.gap + 2
                    SIcon { visible: line.modelData.icon !== ""; name: line.modelData.icon; size: root.picker.m.icon + 2; anchors.verticalCenter: parent.verticalCenter }
                    SText { text: line.modelData.text; font.pixelSize: Math.round(root.picker.m.font * 1.2); font.features: ({ tnum: 1 }); anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, line.width - 16); elide: Text.ElideRight }
                }
            }
        }
        MouseArea {
            id: press
            cursorShape: Qt.PointingHandCursor
            y: -list.topMargin // Also over the empty place before the first and after the last row
            width: list.width
            height: list.contentHeight + list.topMargin * 2
            onPressed: { root.halt(); if (root.picker.focusOnPress) root.forceActiveFocus(Qt.MouseFocusReason); root.keyboard = false; }
            onClicked: event => { // Rows are drawn closer than they lie, so the angle tells which one it is
                const away = event.y + y - list.contentY - list.height / 2, angle = Math.asin(Math.max(-1, Math.min(1, away / root.drum)));
                const at = Math.round((angle * root.drum + list.contentY + list.height / 2 - root.row / 2) / root.row);
                if (!root.picker.items[at]?.enabled) return root.rest();
                root.roll(at);
                root.take(at);
            }
        }
        MouseArea { // The wheel goes by rows
            property real sum: 0
            y: -list.topMargin
            width: list.width
            height: list.contentHeight + list.topMargin * 2
            acceptedButtons: Qt.NoButton
            cursorShape: undefined // Without this every MouseArea sets an arrow over what is below
            onWheel: event => {
                sum += event.angleDelta.y / 120;
                const whole = Math.trunc(sum);
                if (!whole) return;
                sum -= whole;
                for (let i = 0; i < Math.abs(whole); i++) root.step(whole > 0 ? -1 : 1);
            }
        }
    }
    NumberAnimation {
        id: glide
        target: list
        property: "contentY"
        easing.type: Easing.OutCubic
        onFinished: root.rest()
    }
    SSpring { id: spring; target: list; property: "contentY"; response: 0.3; onFinished: root.rest() }
    SForbiddenArea {}
}
