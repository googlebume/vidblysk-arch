import QtQuick

/** Scroll bar of macOS. overlay: thin, over the content, hides at rest, widens under the pointer. legacy: always there, takes its own place.
 * For SScrollView give `axis`, for a plain Flickable or ListView `flickable`, and put the bar next to it, not into it. */
Item {
    id: root
    property SScrollAxis axis
    property Flickable flickable: null
    readonly property var used: axis ?? (flickable ? own : null)
    SFlickAxis { id: own; flick: root.flickable; vertical: root.vertical; onOffsetChanged: if (root.flickable) rest.restart() } // Keys and code move a list without `moving`
    property bool vertical: true
    property string mode: "overlay" // overlay, legacy
    property bool flashing: false
    readonly property bool wide: mode === "legacy" || area.containsMouse || area.pressed
    readonly property bool shown: used !== null && used.scrollable && (mode === "legacy" || flashing || rest.running || used.phase !== "idle" || area.pressed || (area.containsMouse && opacity > 0))
    readonly property real length: (vertical ? height : width) - 4
    readonly property real span: used ? used.maximum - used.minimum : 0
    // Shrinks while the content is pulled past its edge
    readonly property real thumb: used ? Math.max(18, Math.max(28, length * used.view / Math.max(1, used.view + span)) - Math.abs(used.over) * 0.4) : 28
    readonly property real place: used && span > 0 ? 2 + (length - thumb) * Math.max(0, Math.min(1, (used.offset - used.minimum) / span)) : 2
    function flash(): void { rest.restart(); }

    implicitWidth: 15
    implicitHeight: 15
    opacity: shown ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.duration(root.shown ? 80 : 260) } }
    Accessible.role: Accessible.ScrollBar
    Accessible.name: vertical ? Theme.tr("Вертикальна смуга прокрутки") : Theme.tr("Горизонтальна смуга прокрутки")
    Timer { id: rest; interval: 900 * Theme.slow }
    Connections {
        target: root.used
        function onPhaseChanged() { if (root.used.phase === "idle") rest.restart(); }
    }
    Rectangle { // Track
        anchors.fill: parent
        color: root.mode === "legacy" ? Qt.alpha(Theme.label, 0.04) : Qt.alpha(Theme.contentBg, 0.7)
        opacity: root.wide ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
        Rectangle { width: root.vertical ? 1 : parent.width; height: root.vertical ? parent.height : 1; color: Theme.separator }
    }
    Rectangle {
        id: knob
        property real thickness: root.wide ? 9 : 6
        width: root.vertical ? thickness : root.thumb
        height: root.vertical ? root.thumb : thickness
        x: root.vertical ? root.width - thickness - 3 : root.place
        y: root.vertical ? root.place : root.height - thickness - 3
        radius: thickness / 2
        color: Qt.alpha(Theme.label, (Theme.increaseContrast ? 0.35 : 0) + (area.pressed ? 0.62 : area.containsMouse ? 0.52 : 0.38))
        Behavior on thickness { SSpring { response: 0.25 } }
        Behavior on color { SFade {} }
    }
    MouseArea {
        id: area
        cursorShape: Qt.ArrowCursor
        property real grab: -1 // Where the thumb is held, -1: the track
        anchors.fill: parent
        enabled: root.shown
        hoverEnabled: true
        preventStealing: true
        function at(e: var): real { return root.vertical ? e.y : e.x; }
        function follow(p: real): void {
            root.used.hold(root.used.minimum + (p - 2) / Math.max(1, root.length - root.thumb) * root.span);
        }
        function page(): void {
            const p = root.vertical ? mouseY : mouseX;
            if (p >= root.place && p <= root.place + root.thumb) return pager.stop();
            const from = root.used.springing ? root.used.goal : root.used.offset;
            root.used.scrollTo(from + (p < root.place ? -1 : 1) * root.used.view * 0.9, true);
        }
        onPressed: e => {
            const p = at(e);
            grab = p >= root.place && p <= root.place + root.thumb ? p - root.place : -1;
            if (grab >= 0) return;
            if (e.modifiers & Qt.AltModifier) { grab = root.thumb / 2; follow(p - grab); } // Option: jump to the spot
            else { page(); pager.start(); }
        }
        onPositionChanged: e => { if (pressed && grab >= 0) follow(at(e) - grab); }
        onReleased: { pager.stop(); if (grab >= 0) root.used.release(0); grab = -1; }
        onCanceled: { pager.stop(); if (grab >= 0) root.used.release(0); grab = -1; }
        Timer { id: pager; interval: 260; repeat: true; onTriggered: area.page() }
    }
}
