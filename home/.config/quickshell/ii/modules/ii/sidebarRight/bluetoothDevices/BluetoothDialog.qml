import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight
import QtQuick

WindowDialog {
    id: root
    backgroundHeight: 600

    DialogHeader {
        text: Translation.tr("Bluetooth devices")
        working: list.searching
    }
    BluetoothList { id: list }
    DialogButtons {
        text: Translation.tr("Details")
        onDetails: {
            Launch.shell(`${Config.options.apps.bluetooth}`);
            GlobalStates.sidebarRightOpen = false;
        }
        onDone: root.dismiss()
    }
}
