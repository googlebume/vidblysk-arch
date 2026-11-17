import QtQuick
import "SMenuMotion.js" as Motion

/** One place of SDock: an icon that stands on the common line, or a separator. `start` is its place without the magnification. */
Item {
    id: root
    property var dock
    property var entry: ({}) // { id, name, icon, colors, running, badge } or { separator: true }
    readonly property bool separator: entry.separator === true
    readonly property real restWidth: separator ? dock.separatorWidth : dock.tileWidth
    property real goal: 0 // Place in the row
    property real start: goal
    property bool ready: false
    Component.onCompleted: ready = true
    Behavior on start { enabled: root.ready && !root.dragged && !root.dock.laying; SSpring { response: 0.36; dampingFraction: 0.72 } }
    readonly property bool dragged: dock.dragged === root
    readonly property bool bouncing: jump.running
    readonly property real zoom: restWidth > 0 ? width / restWidth : 1
    readonly property real iconTop: height - dock.foot - dock.iconSize * zoom - lift

    x: dock.warp(start)
    width: dock.warp(start + restWidth) - x
    height: dock.panelHeight
    z: dragged || away.running ? 5 : 1
    Accessible.role: separator ? Accessible.Separator : Accessible.Button
    Accessible.name: entry.name ?? ""
    Accessible.description: entry.running ? Theme.tr("Запущено") : ""
    Accessible.focused: dock.activeFocus && dock.current === root
    Accessible.onPressAction: dock.launch(root)

    // Dragged: the icon goes with the pointer, on release it falls back into the row
    property real offX: 0
    property real offY: 0
    property var speed: [0, 0]
    function letGo(vx: real, vy: real): void { speed = [vx, vy]; away.running = true; }
    FrameAnimation {
        id: away
        running: false
        onTriggered: {
            const n = [root.offX, root.offY], v = root.speed.slice(), [k, c] = Motion.spring(Theme, 0.39, 0.65), moving = Motion.run(n, v, [0, 0], k, c, Math.min(frameTime, 0.05) / Theme.slow);
            root.offX = n[0]; root.offY = n[1]; root.speed = v;
            running = moving && !Theme.reduceMotion;
            if (!running) root.offX = root.offY = 0;
        }
    }

    property real lift: 0
    function bounce(): void { if (!Theme.reduceMotion) { land.stop(); jump.restart(); } }
    SequentialAnimation { // Until it runs
        id: jump
        loops: 12
        NumberAnimation { target: root; property: "lift"; to: root.dock.iconSize * 0.5; duration: Theme.duration(330); easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "lift"; to: 0; duration: Theme.duration(330); easing.type: Easing.InQuad }
    }
    readonly property bool runs: entry.running === true
    onRunsChanged: if (runs && jump.running) { jump.stop(); land.start(); }
    SequentialAnimation {
        id: land
        NumberAnimation { target: root; property: "lift"; to: 0; duration: Theme.duration(190); easing.type: Easing.InQuad }
        NumberAnimation { target: root; property: "squash"; to: 0.07; duration: Theme.duration(70); easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "squash"; to: 0; duration: Theme.duration(260); easing.type: Easing.OutBack }
    }
    property real squash: 0
    readonly property rect iconBox: { // Where the icon is, in the row
        const s = dock.iconSize * zoom;
        return Qt.rect(x + (width - s) / 2 + offX, height - dock.foot - s - lift + offY, s, s);
    }

    Item { // Drawn in the biggest size and scaled down, so it stays sharp
        id: art
        visible: !root.separator
        readonly property real full: root.dock.iconSize * 2
        width: full; height: full
        x: (root.width - width) / 2 + root.offX
        y: root.height - root.dock.foot - height - root.lift + root.offY
        transformOrigin: Item.Bottom
        scale: root.zoom * root.dock.iconSize / full
        transform: Scale { origin.x: art.full / 2; origin.y: art.full; xScale: 1 + root.squash; yScale: 1 - root.squash }
        Loader {
            anchors.fill: parent
            sourceComponent: root.entry.drawing ?? plain
            Component {
                id: plain
                Rectangle {
                    radius: width * 0.235
                    gradient: Gradient { GradientStop { position: 0; color: root.entry.colors?.[0] ?? Theme.gray } GradientStop { position: 1; color: root.entry.colors?.[1] ?? Theme.gray } }
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.25)
                    SIcon { anchors.centerIn: parent; name: root.entry.icon ?? ""; size: parent.width * 0.62; filled: true; color: root.entry.ink ?? "#ffffff" }
                }
            }
        }
        Rectangle { // Pressed
            anchors.fill: parent
            radius: width * 0.235
            color: "#000000"
            opacity: root.dock.pressed === root ? 0.38 : 0
            visible: opacity > 0
            Behavior on opacity { enabled: root.dock.pressed !== root; NumberAnimation { duration: Theme.duration(180) } }
        }
        Rectangle { // Badge
            visible: root.entry.badge !== undefined
            anchors { right: parent.right; top: parent.top; margins: -8 }
            height: 36; width: Math.max(height, count.implicitWidth + 18); radius: height / 2
            color: Theme.red
            SText { id: count; anchors.centerIn: parent; text: String(root.entry.badge ?? ""); font.pixelSize: 23; font.weight: 600; color: Theme.onColor(Theme.red) }
        }
    }
    Rectangle { // Running
        visible: opacity > 0
        opacity: root.runs && !root.dragged ? 0.85 : 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - height - Math.max(2, Math.floor((root.dock.foot - height) / 2))
        width: 4; height: 4; radius: 2
        color: Theme.label
        Behavior on opacity { NumberAnimation { duration: Theme.duration(200) } }
    }
    Rectangle {
        visible: root.separator
        anchors.horizontalCenter: parent.horizontalCenter
        width: 1; height: Math.round(root.dock.panelHeight * 0.62); y: (root.dock.panelHeight - height) / 2
        color: Qt.alpha(Theme.label, Theme.increaseContrast ? 0.6 : 0.24)
    }
}
