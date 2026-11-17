import QtQuick

/** Overlay scroller of a list: appears while it moves or under the pointer, thicker on hover, can be dragged. */
Item {
    id: root
    required property Flickable flick
    property bool vertical: true
    readonly property real size: vertical ? flick.height : flick.width
    readonly property real total: vertical ? flick.contentHeight : flick.contentWidth
    readonly property real at: vertical ? flick.contentY : flick.contentX
    readonly property real track: (vertical ? height : width) - 4
    readonly property real knobLength: Math.max(26, track * Math.min(1, size / Math.max(1, total)))
    readonly property real progress: Math.max(0, Math.min(1, at / Math.max(1, total - size)))
    readonly property bool wide: mouse.containsMouse || mouse.pressed
    property bool recent: false
    visible: total > size + 1
    width: vertical ? 14 : undefined
    height: vertical ? undefined : 14
    onAtChanged: { recent = true; rest.restart(); }
    Timer { id: rest; interval: 900; onTriggered: root.recent = false }
    Rectangle {
        property real thick: root.wide ? 9 : 6
        opacity: root.recent || root.wide ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(200) } }
        Behavior on thick { SSpring { response: 0.2 } }
        color: Theme.label3
        radius: thick / 2
        x: root.vertical ? root.width - thick - 3 : 2 + (root.track - width) * root.progress
        y: root.vertical ? 2 + (root.track - height) * root.progress : root.height - thick - 3
        width: root.vertical ? thick : root.knobLength
        height: root.vertical ? root.knobLength : thick
    }
    MouseArea {
        id: mouse
        cursorShape: Qt.ArrowCursor
        property real grab: 0
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        function to(event: var): void {
            const p = ((root.vertical ? event.y : event.x) - 2 - grab) / Math.max(1, root.track - root.knobLength);
            const at = Math.max(0, Math.min(1, p)) * (root.total - root.size);
            if (root.vertical) root.flick.contentY = at; else root.flick.contentX = at;
        }
        onPressed: event => {
            const start = 2 + (root.track - root.knobLength) * root.progress, p = root.vertical ? event.y : event.x;
            grab = p >= start && p <= start + root.knobLength ? p - start : root.knobLength / 2;
            to(event);
        }
        onPositionChanged: event => { if (pressed) to(event); }
    }
}
