import qs.kit
import qs.services
import qs.services.network
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight
import QtQuick
import Quickshell

/** The networks around, in the dialog of the sidebar and in the menu of a desktop widget. */
DialogListFrame {
    id: root
    readonly property alias contentHeight: list.contentHeight
    readonly property alias count: list.count
    signal leaving // The sign-in page opens in a browser

    StyledListView {
        id: list
        anchors.fill: parent
        clip: true
        spacing: 0
        animateAppearance: false
        model: ScriptModel {
            values: Network.wifiEnabled ? Network.friendlyWifiNetworks : []
        }
        delegate: WifiNetworkItem {
            required property WifiAccessPoint modelData
            wifiNetwork: modelData
            onLeaving: root.leaving()
        }
    }
    SContentUnavailable {
        id: nothing
        readonly property bool off: !Network.wifiEnabled && !Network.wifiScanning
        anchors.fill: parent
        visible: list.count === 0
        icon: Network.wifiScanning ? "wifi_find" : "wifi_off"
        title: Network.wifiScanning ? Translation.tr("Searching…") : off ? Translation.tr("Wi-Fi is off") : Translation.tr("No networks found")
        SButton { visible: !Network.wifiScanning && !nothing.off; text: Translation.tr("Search again"); borderShape: "capsule"; onTriggered: Network.rescanWifi() }
    }
}
