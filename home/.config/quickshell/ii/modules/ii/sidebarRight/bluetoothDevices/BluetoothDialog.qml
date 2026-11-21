import qs
import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight
import QtQuick
import Quickshell.Bluetooth
import Quickshell

WindowDialog {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool searching: adapter?.discovering ?? false
    backgroundHeight: 600

    DialogHeader {
        text: Translation.tr("Bluetooth devices")
        working: root.searching
    }
    DialogListFrame {
        StyledListView {
            id: list
            anchors.fill: parent
            clip: true
            spacing: 0
            animateAppearance: false
            model: ScriptModel {
                values: BluetoothStatus.friendlyDeviceList
            }
            delegate: BluetoothDeviceItem {
                required property BluetoothDevice modelData
                device: modelData
            }
        }
        SContentUnavailable {
            anchors.fill: parent
            visible: list.count === 0
            icon: root.adapter ? "bluetooth_searching" : "bluetooth_disabled"
            title: !root.adapter ? Translation.tr("Bluetooth is not available") : root.searching ? Translation.tr("Searching…") : Translation.tr("No devices")
        }
    }
    DialogButtons {
        text: Translation.tr("Details")
        onDetails: {
            Launch.shell(`${Config.options.apps.bluetooth}`);
            GlobalStates.sidebarRightOpen = false;
        }
        onDone: root.dismiss()
    }
}
