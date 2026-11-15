import QtQuick
import QtQuick.Effects
import "SAnimMath.js" as Anim

/**
 * .matchedGeometryEffect and .navigationTransition(.zoom(sourceID:in:)): `source` grows into a detail that fills this item.
 * `open` runs it. It can be caught in flight and thrown: down closes, up opens, and the grabbed point stays under the pointer.
 * `compact` is the look at the source, `detail` the look when it is open.
 */
Item {
    id: root
    property Item source: null
    property bool open: false
    property Component compact
    property Component detail
    property real inset: 0
    property real sourceRadius: Theme.radius.card
    property real openRadius: Theme.radius.card
    property color color: Theme.raisedBg
    readonly property real progress: p.value
    readonly property bool flying: p.running || sx.running || drag.active || drag.touching
    readonly property bool present: open || p.value > 0.001 || flying
    signal closed

    readonly property rect home: { open; source; width; return source ? place() : Qt.rect(width / 2, height / 2, 0, 0); }
    readonly property rect full: Qt.rect(inset, inset, width - inset * 2, height - inset * 2)
    function place(): rect { return source.mapToItem(root, 0, 0, source.width, source.height); }
    function lerp(a: real, b: real): real { return a + (b - a) * p.value; }

    onOpenChanged: { p.dampingFraction = 1; p.target = open ? 1 : 0; }
    onPresentChanged: if (!present) closed()
    SSpringValue { id: p; response: 0.45 }
    SSpringValue { id: sx; response: 0.4; dampingFraction: 0.85 } // How far the pointer has pulled it from its path
    SSpringValue { id: sy; response: 0.4; dampingFraction: 0.85 }

    Rectangle { // What is behind steps back
        anchors.fill: parent
        radius: root.openRadius
        color: Theme.scrim
        opacity: Math.max(0, Math.min(1, p.value))
        visible: opacity > 0
        MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor; enabled: root.open; onClicked: root.open = false }
    }
    Item {
        id: panel
        visible: root.present && root.source !== null
        readonly property real fade: Theme.reduceMotion ? 1 : 0 // Less motion: it appears in place
        x: (fade ? root.full.x : root.lerp(root.home.x, root.full.x)) + sx.value
        y: (fade ? root.full.y : root.lerp(root.home.y, root.full.y)) + sy.value
        width: Math.max(1, fade ? root.full.width : root.lerp(root.home.width, root.full.width))
        height: Math.max(1, fade ? root.full.height : root.lerp(root.home.height, root.full.height))
        opacity: fade ? Math.max(0, Math.min(1, p.value)) : 1
        readonly property real radius: root.lerp(root.sourceRadius, root.openRadius)
        SShadow { anchors.fill: parent; radius: panel.radius; blur: 30 * Math.min(1, p.value); offset.y: 10 * p.value; color: Theme.shadow; visible: p.value > 0.01 }
        Rectangle { anchors.fill: parent; radius: panel.radius; color: root.color }
        MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor } // A click on the panel is not a click on what is behind it
        Item {
            anchors.fill: parent
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
            Loader { anchors.fill: parent; active: panel.visible; sourceComponent: root.compact; visible: !panel.fade && p.value < 0.84 } // Stays until the detail covers it
            Loader { anchors.fill: parent; active: panel.visible; sourceComponent: root.detail; opacity: panel.fade ? 1 : Math.max(0, Math.min(1, p.value * 1.8 - 0.5)); visible: opacity > 0 }
        }
        Item { id: mask; anchors.fill: parent; visible: false; layer.enabled: true; Rectangle { anchors.fill: parent; radius: panel.radius; antialiasing: true } }

        SDragGesture {
            id: drag
            property point grip // The grabbed point, as a share of the panel
            property real startP: 1
            minimumDistance: 2
            enabled: !Theme.reduceMotion
            onBegan: { // Stops under the finger at once
                startP = p.value;
                p.hold(); sx.hold(); sy.hold();
                grip = Qt.point(startLocation.x / panel.width, startLocation.y / panel.height);
            }
            onChanged: {
                const down = translation.y / (root.height * 0.9);
                p.track(Anim.clamp(startP - (startP > 0.98 ? Math.max(0, down) + Math.abs(translation.x) / root.width * 0.25 : down), 0.25, 1));
                const at = Qt.point(origin.x + translation.x, origin.y + translation.y), here = root.mapFromItem(null, at.x, at.y);
                sx.track(here.x - grip.x * panel.width - root.lerp(root.home.x, root.full.x));
                sy.track(here.y - grip.y * panel.height - root.lerp(root.home.y, root.full.y));
            }
            onLifted: root.settle()
            onEnded: {
                const speed = velocity;
                const end = p.value - Anim.project(speed.y, 0.995) / root.height;
                root.open = end > 0.72;
                p.dampingFraction = 0.82; // It was thrown: a little life at the end
                sx.animateTo(0, speed.x);
                sy.animateTo(0, speed.y);
                if (!root.open) p.animateTo(0, 0); else p.animateTo(1, 0);
            }
        }
    }
    /** Caught and let go without a move: goes on to where it was going */
    function settle(): void {
        const goal = open ? 1 : 0;
        if (p.target !== goal) p.target = goal;
        sx.target = 0;
        sy.target = 0;
    }
}
