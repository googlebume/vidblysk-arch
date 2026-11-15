import QtQuick

/** Overlay scroll bar of macOS for text and lists: shows while scrolling, grows under the pointer, can be dragged */
Item {
    id: root
    property Flickable flickable: parent as Flickable
    property bool always: false
    readonly property real ratio: flickable && flickable.contentHeight > 0 ? flickable.height / flickable.contentHeight : 1
    readonly property bool needed: ratio < 0.999
    readonly property bool wide: mouse.containsMouse || mouse.pressed
    readonly property real thumb: Math.max(26, height * ratio)
    readonly property real range: Math.max(1, (flickable?.contentHeight ?? 0) - (flickable?.height ?? 0))
    parent: flickable
    anchors { right: parent?.right; top: parent?.top; bottom: parent?.bottom; margins: 2 }
    width: 12
    z: 10
    visible: needed
    Accessible.role: Accessible.ScrollBar
    Accessible.name: Theme.tr("Прокрутка")
    Connections { target: root.flickable; function onContentYChanged() { linger.restart(); } }
    Timer { id: linger; interval: 900 }
    Rectangle {
        anchors.right: parent.right
        y: Math.max(0, Math.min(root.height - height, (root.flickable?.contentY ?? 0) / root.range * (root.height - height)))
        width: root.wide ? 9 : 6
        height: root.thumb
        radius: width / 2
        color: mouse.pressed ? Theme.label2 : Theme.label3
        opacity: root.always || linger.running || root.wide ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(220) } }
        Behavior on width { SSpring { response: 0.2 } }
    }
    MouseArea {
        id: mouse
        property real grab: 0
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.ArrowCursor
        function scroll(y: real): void { root.flickable.contentY = Math.max(0, Math.min(1, (y - grab) / Math.max(1, height - root.thumb))) * root.range; }
        onPressed: e => {
            const top = root.flickable.contentY / root.range * (height - root.thumb);
            grab = e.y >= top && e.y <= top + root.thumb ? e.y - top : root.thumb / 2;
            scroll(e.y);
        }
        onPositionChanged: e => { if (pressed) scroll(e.y); }
    }
}
