import QtQuick

/** NSLevelIndicator, style .rating: whole symbols only. Click, drag, arrows, digits; a click on the last chosen one takes it away */
SControl {
    id: root
    property int value: 0
    property int maximum: 5
    property string symbol: "star"
    property bool editable: true
    signal edited(int value)
    readonly property int minimumValue: 0 // Read by Accessible
    readonly property int maximumValue: maximum
    readonly property real stepSize: 1
    readonly property real cell: m.icon + 3
    property int preview: -1 // Under the pressed pointer
    readonly property int shown: preview >= 0 ? preview : value

    function set(v: int): void {
        const next = Math.max(0, Math.min(maximum, v));
        if (!editable || next === value) return;
        Theme.write(root, "value", next);
        edited(next);
    }
    tint: Theme.orange
    focusable: editable
    label: Theme.tr("Рейтинг")
    role: editable ? Accessible.Slider : Accessible.StaticText
    Accessible.description: `${value} / ${maximum}`
    Accessible.onIncreaseAction: set(value + 1)
    Accessible.onDecreaseAction: set(value - 1)
    implicitWidth: cell * maximum
    implicitHeight: Math.max(m.icon + 4, 18)
    Keys.onRightPressed: { byKeyboard = true; set(value + 1); }
    Keys.onUpPressed: { byKeyboard = true; set(value + 1); }
    Keys.onLeftPressed: { byKeyboard = true; set(value - 1); }
    Keys.onDownPressed: { byKeyboard = true; set(value - 1); }
    Keys.onDigit0Pressed: set(0)
    Keys.onPressed: event => { if (event.key > Qt.Key_0 && event.key <= Qt.Key_9) { set(event.key - Qt.Key_0); event.accepted = true; } }

    plate: body
    Rectangle { id: body; anchors.fill: parent; radius: Theme.radius.small; color: "transparent"; SFocusRing { shown: root.focusVisible } }
    Row {
        anchors.verticalCenter: parent.verticalCenter
        Repeater {
            model: root.maximum
            Item {
                id: star
                required property int index
                readonly property bool on: index < root.shown
                width: root.cell
                height: root.m.icon
                Rectangle { // An empty place in an editable one is a dot, as on macOS
                    anchors.centerIn: parent
                    visible: !star.on && root.editable
                    width: 4; height: 4; radius: 2
                    color: root.hovered ? Theme.label2 : Theme.label3
                }
                SIcon {
                    anchors.centerIn: parent
                    name: root.symbol
                    size: root.m.icon + 1
                    filled: true
                    color: Theme.windowActive ? root.tint : Theme.label2
                    opacity: star.on ? 1 : 0
                    scale: star.on || Theme.reduceMotion ? 1 : 0.4
                    Behavior on scale { SSpring { response: 0.28; dampingFraction: 0.6; epsilon: 0.001 } }
                    Behavior on opacity { NumberAnimation { duration: Theme.duration(100) } }
                }
            }
        }
    }
    MouseArea {
        property int before
        property bool moved
        property int first
        anchors.fill: parent
        enabled: root.editable
        cursorShape: root.editable ? Qt.PointingHandCursor : Qt.ArrowCursor
        preventStealing: true
        function at(x: real): int { return Math.max(0, Math.min(root.maximum, Math.floor(x / root.cell) + 1)); }
        onPressed: event => {
            root.forceActiveFocus(Qt.MouseFocusReason);
            root.byKeyboard = false;
            before = root.value;
            moved = false;
            first = root.preview = at(event.x);
            if (root.flows) SLiquid.press(root, event.x, event.y); // This area covers the one of SControl
        }
        onPositionChanged: event => {
            const inside = event.y > -30 && event.y < height + 30; // Far away cancels
            root.preview = inside ? at(event.x) : before;
            if (root.preview !== first) moved = true;
            SLiquid.move(root, event.x, event.y);
        }
        onReleased: {
            SLiquid.release(root);
            const next = !moved && root.preview === before ? before - 1 : root.preview;
            root.preview = -1;
            root.set(next);
        }
        onCanceled: { SLiquid.release(root); root.preview = -1; }
    }
}
