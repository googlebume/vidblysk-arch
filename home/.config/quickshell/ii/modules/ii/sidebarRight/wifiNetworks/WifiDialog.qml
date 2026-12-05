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
        text: Translation.tr("Connect to Wi-Fi")
        working: Network.wifiScanning
    }
    WifiList { onLeaving: GlobalStates.sidebarRightOpen = false }
    DialogButtons {
        text: Translation.tr("Details")
        onDetails: {
            Launch.shell(`${Network.ethernet ? Config.options.apps.networkEthernet : Config.options.apps.network}`);
            GlobalStates.sidebarRightOpen = false;
        }
        onDone: root.dismiss()
    }
}
