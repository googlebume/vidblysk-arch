import QtQuick
import "SDateMath.js" as M

/** One drum of a wheel picker. Follows the pointer, goes on with its speed and stops on a value. */
Item {
    id: root
    property int count: 0
    property int index: 0
    property bool wraps: false // Goes round: hours, minutes, days, months
    property var textAt: i => String(i)
    property var allowedAt: i => true
    property string label
    property int alignment: Text.AlignHCenter
    property real row: Math.round(28 * Math.max(1, Theme.textScale))
    signal picked(int index)

    function wrapped(k: int): int { return wraps ? M.mod(k, count) : k; }
    function near(i: int): real { return wraps ? i + Math.round((glide.value - i) / count) * count : i; }
    function choose(k: real, speed: var): void {
        const to = wraps ? Math.round(k) : Math.max(0, Math.min(count - 1, Math.round(k))), i = wrapped(to);
        glide.go(to, speed);
        if (i !== index) picked(i);
        // The owner may refuse a value out of its range
        Qt.callLater(() => { if (wrapped(glide.target) !== root.index) glide.go(near(root.index)); });
    }
    onIndexChanged: if (!mouse.pressed && wrapped(glide.target) !== index) glide.go(near(index))
    onCountChanged: if (count) glide.set(Math.min(index, count - 1))
    Component.onCompleted: glide.set(index)

    implicitWidth: 56
    implicitHeight: row * 5
    activeFocusOnTab: enabled
    clip: true
    Accessible.role: Accessible.SpinBox
    Accessible.name: label
    Accessible.description: textAt(index)
    Accessible.focusable: true
    Accessible.onIncreaseAction: choose(glide.target + 1)
    Accessible.onDecreaseAction: choose(glide.target - 1)
    Keys.onPressed: event => {
        const by = { [Qt.Key_Up]: -1, [Qt.Key_Down]: 1, [Qt.Key_PageUp]: -5, [Qt.Key_PageDown]: 5 }[event.key];
        if (by) choose(glide.target + by);
        else if (event.key === Qt.Key_Home) choose(near(0));
        else if (event.key === Qt.Key_End) choose(near(count - 1));
        else return;
        event.accepted = true;
    }

    SDateGlide { id: glide; response: 0.45; epsilon: 0.002 }
    Rectangle {
        visible: root.activeFocus
        anchors { left: parent.left; right: parent.right; margins: 1; verticalCenter: parent.verticalCenter }
        height: root.row
        radius: 7
        color: "transparent"
        border { width: 2; color: Theme.focusRing }
    }
    Repeater {
        model: root.count ? 9 : 0
        SText { // Nine slots go round, so a text changes only when its slot gets a new value
            id: item
            required property int index
            readonly property int base: Math.round(glide.value)
            readonly property int k: base - 4 + M.mod(index - base, 9)
            readonly property real away: k - glide.value
            readonly property real angle: away * 21
            readonly property bool real: root.wraps || (k >= 0 && k < root.count)
            visible: real && Math.abs(angle) < 85
            width: root.width - 12
            x: 6
            y: root.height / 2 - height / 2 + Math.sin(angle * Math.PI / 180) * root.row * 2.6
            horizontalAlignment: root.alignment
            text: real ? root.textAt(root.wrapped(k)) : ""
            style: "title3"
            font.features: ({ tnum: 1 })
            color: real && !root.allowedAt(root.wrapped(k)) ? Theme.label3 : Theme.label
            opacity: Math.max(0, 1 - Math.abs(away) * 0.27)
            transform: Scale { origin.y: item.height / 2; yScale: Math.cos(item.angle * Math.PI / 180) } // A real turn around X would sink behind the band
        }
    }
    MouseArea {
        id: mouse
        cursorShape: Qt.PointingHandCursor
        property real startY
        property real startValue
        property real lastY
        property real lastTime
        property real speed
        property bool moved
        anchors.fill: parent
        preventStealing: true
        onPressed: event => {
            root.forceActiveFocus(Qt.MouseFocusReason);
            glide.grab();
            startY = lastY = event.y; startValue = glide.value; lastTime = Date.now(); speed = 0; moved = false;
        }
        onPositionChanged: event => {
            if (Math.abs(event.y - startY) > 3) moved = true;
            if (!moved) return;
            let v = startValue - (event.y - startY) / root.row;
            const edge = Math.max(0, Math.min(root.count - 1, v));
            if (!root.wraps && v !== edge) v = edge + (v - edge) * 0.35;
            const now = Date.now(), dt = Math.max(1, now - lastTime) / 1000;
            speed = speed * 0.4 + (-(event.y - lastY) / root.row / dt) * 0.6;
            lastY = event.y; lastTime = now;
            glide.value = v;
        }
        onReleased: event => {
            if (!moved) return root.choose(glide.value + (event.y - height / 2) / root.row, 0);
            const v = Date.now() - lastTime > 80 ? 0 : speed;
            root.choose(glide.value + v * 0.22, v);
        }
        onCanceled: root.choose(glide.value, 0)
        onWheel: event => root.choose(glide.target - Math.sign(event.angleDelta.y), undefined)
    }
    SForbiddenArea {}
}
