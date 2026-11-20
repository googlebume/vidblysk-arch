import qs.services
import qs.kit
import QtQuick
import Quickshell

/**
 * An app in the grid: the icon and its name.
 */
MouseArea {
    id: root
    required property var modelData
    property bool selected: false
    hoverEnabled: true
    cursorShape: dragged && pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
    signal activated()
    signal scrolled(var event)
    signal dragMoved(real distance)
    signal dragEnded()

    property real startX: 0
    property bool dragged: false
    // The item moves together with the page, so distances are measured in the window
    onPressed: mouse => {
        startX = mapToItem(null, mouse.x, 0).x;
        dragged = false;
    }
    onPositionChanged: mouse => {
        if (!pressed) return; // Hover reports movement too
        const distance = mapToItem(null, mouse.x, 0).x - startX;
        if (!dragged && Math.abs(distance) < 8) return;
        dragged = true;
        dragMoved(distance);
    }
    onReleased: if (dragged) dragEnded()
    onCanceled: if (dragged) dragEnded()
    onClicked: if (!dragged) activated()
    onWheel: event => scrolled(event)
    Accessible.role: Accessible.Button
    Accessible.name: modelData.name
    Accessible.onPressAction: activated()

    readonly property real iconSize: Math.max(48, Math.min(96, height - 52))

    Rectangle {
        anchors.centerIn: column
        width: Math.min(root.width - 6, root.iconSize + 44)
        height: column.height + 16
        radius: Theme.radius.window
        visible: root.selected || Theme.increaseContrast && root.containsMouse
        color: root.selected ? Theme.fillPressed : Theme.fillHover
        border.width: Theme.increaseContrast ? 1 : 0
        border.color: Theme.label2
    }
    Column {
        id: column
        anchors.centerIn: parent
        spacing: 8
        LaunchpadIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.iconSize
            height: root.iconSize
            entry: root.modelData
            readonly property bool down: root.pressed && !root.dragged
            opacity: down ? 0.6 : 1
            Behavior on opacity { enabled: !root.pressed; NumberAnimation { duration: Theme.duration(160) } }
        }
        SText {
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.width - 12
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: root.modelData.name
        }
    }
}
