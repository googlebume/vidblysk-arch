import qs
import qs.kit
import QtQuick

/** A capsule that opens an address and closes the sidebar. Children stand before the text. */
SControl {
    id: root
    property string text
    property string address
    default property alias leading: mark.data
    height: 28
    width: Math.min(implicitWidth, parent?.width ?? implicitWidth)
    implicitWidth: words.x + words.implicitWidth + 12
    label: text
    role: Accessible.Link
    cursorShape: Qt.PointingHandCursor
    onClicked: {
        if (!address) return;
        Qt.openUrlExternally(address);
        GlobalStates.sidebarLeftOpen = false;
    }
    plate: Rectangle {
        parent: root
        anchors.fill: parent
        radius: height / 2
        color: root.down ? Theme.fillPressed : root.hovered ? Theme.fillHover : Theme.fill
        Behavior on color { enabled: !root.down; SFade {} }
        SFocusRing { shown: root.focusVisible }
    }
    Item { id: mark; x: 6; width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter }
    SText { id: words; x: 30; width: root.width - x - 12; anchors.verticalCenter: parent.verticalCenter; text: root.text; elide: Text.ElideRight }
}
