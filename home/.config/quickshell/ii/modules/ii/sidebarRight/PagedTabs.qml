import qs.kit
import QtQuick
import QtQuick.Controls

/** Segments over pages that are also swiped. A page is built when it comes into view for the first time. */
Item {
    id: root
    property var tabs: [] // [{ name, icon }]
    property list<Component> pages
    property alias currentIndex: pager.currentIndex
    function step(by: int): void { pager.currentIndex = Math.max(0, Math.min(tabs.length - 1, pager.currentIndex + by)); }
    Keys.onPressed: event => {
        const by = event.key === Qt.Key_PageDown ? 1 : event.key === Qt.Key_PageUp ? -1 : 0;
        if (!by || event.modifiers !== Qt.NoModifier) return;
        step(by);
        event.accepted = true;
    }
    SPicker {
        id: picker
        width: parent.width
        pickerStyle: "segmented"
        options: root.tabs.map((tab, i) => ({ text: tab.name, icon: tab.icon, tag: i }))
        selection: pager.currentIndex
        onPicked: tag => {
            pager.currentIndex = tag;
            selection = Qt.binding(() => pager.currentIndex);
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => root.step(-Math.sign(event.angleDelta.y))
        }
    }
    SwipeView {
        id: pager
        anchors { fill: parent; topMargin: picker.height + 8 }
        spacing: 10
        clip: true
        Repeater {
            model: root.pages
            Loader {
                id: page
                required property Component modelData
                required property int index
                property bool wanted: false
                readonly property bool near: SwipeView.isCurrentItem || pager.contentItem.moving
                onNearChanged: if (near) wanted = true
                Component.onCompleted: if (near) wanted = true
                active: wanted
                enabled: SwipeView.isCurrentItem // Tab does not go to the hidden page
                sourceComponent: modelData
            }
        }
    }
}
