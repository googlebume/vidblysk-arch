import qs
import qs.kit
import qs.services
import qs.services.network
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight
import QtQuick
import Quickshell

WindowDialog {
    id: root
    backgroundHeight: 600

    DialogHeader {
        text: Translation.tr("Connect to Wi-Fi")
        working: Network.wifiScanning
    }
    DialogListFrame {
        StyledListView {
            id: list
            anchors.fill: parent
            clip: true
            spacing: 0
            animateAppearance: false
            model: ScriptModel {
                values: Network.friendlyWifiNetworks
            }
            delegate: WifiNetworkItem {
                required property WifiAccessPoint modelData
                wifiNetwork: modelData
            }
        }
        SContentUnavailable {
            anchors.fill: parent
            visible: list.count === 0
            icon: Network.wifiScanning ? "wifi_find" : "wifi_off"
            title: Network.wifiScanning ? Translation.tr("Searching…") : Translation.tr("No networks found")
            SButton { visible: !Network.wifiScanning; text: Translation.tr("Search again"); borderShape: "capsule"; onTriggered: Network.rescanWifi() }
        }
    }
    DialogButtons {
        text: Translation.tr("Details")
        onDetails: {
            Launch.shell(`${Network.ethernet ? Config.options.apps.networkEthernet : Config.options.apps.network}`);
            GlobalStates.sidebarRightOpen = false;
        }
        onDone: root.dismiss()
    }
}
