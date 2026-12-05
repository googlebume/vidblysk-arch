import qs.kit
import qs.services
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight
import QtQuick
import Quickshell
import Quickshell.Bluetooth

/** Paired and found devices, in the dialog of the sidebar and in the menu of a desktop widget. */
DialogListFrame {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool searching: adapter?.discovering ?? false
    readonly property alias contentHeight: list.contentHeight
    readonly property alias count: list.count

    StyledListView {
        id: list
        anchors.fill: parent
        clip: true
        spacing: 0
        animateAppearance: false
        model: ScriptModel {
            values: BluetoothStatus.enabled ? BluetoothStatus.friendlyDeviceList : []
        }
        delegate: BluetoothDeviceItem {
            required property BluetoothDevice modelData
            device: modelData
        }
    }
    SContentUnavailable {
        anchors.fill: parent
        visible: list.count === 0
        icon: BluetoothStatus.enabled ? "bluetooth_searching" : "bluetooth_disabled"
        title: !root.adapter ? Translation.tr("Bluetooth is not available") : !BluetoothStatus.enabled ? Translation.tr("Bluetooth is off") : root.searching ? Translation.tr("Searching…") : Translation.tr("No devices")
    }
}
