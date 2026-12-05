import qs.kit
import qs.services
import qs.services.network
import qs.modules.ii.sidebarRight
import QtQuick

DialogRow {
    id: root
    required property WifiAccessPoint wifiNetwork
    readonly property bool connecting: Network.wifiConnectTarget === wifiNetwork && !wifiNetwork?.active
    readonly property bool asking: wifiNetwork?.askingPassword ?? false
    readonly property bool open: (wifiNetwork?.active && (wifiNetwork?.security ?? "").trim().length === 0) ?? false // Often behind a login page
    readonly property int strength: wifiNetwork?.strength ?? 0
    signal leaving // For the sign-in page of the network
    property bool tried: false // A password was sent, so a new question means that it did not work

    icon: strength > 80 ? "signal_wifi_4_bar" : strength > 60 ? "network_wifi_3_bar" : strength > 40 ? "network_wifi_2_bar" : strength > 20 ? "network_wifi_1_bar" : "signal_wifi_0_bar"
    title: wifiNetwork?.ssid ?? Translation.tr("Unknown network")
    status: connecting ? Translation.tr("Connecting…") : wifiNetwork?.active ? Translation.tr("Connected") : ""
    mark: wifiNetwork?.active ? "check" : wifiNetwork?.isSecure ? "lock" : ""
    markColor: wifiNetwork?.active ? Theme.accent : Theme.label2
    selected: wifiNetwork?.active ?? false
    working: connecting
    rowEnabled: !connecting
    expanded: asking || open
    onClicked: if (!asking) Network.connectToWifiNetwork(wifiNetwork)
    onSelectedChanged: if (selected) tried = false

    Loader {
        width: parent.width
        active: root.asking
        visible: active
        onLoaded: item.focusField()
        sourceComponent: Column {
            spacing: 8
            function focusField(): void { Qt.callLater(() => field.input?.forceActiveFocus(Qt.TabFocusReason)); }
            function send(): void {
                if (field.text === "") return;
                root.tried = true;
                Network.changePassword(root.wifiNetwork, field.text);
            }
            SSecureField {
                id: field
                width: parent.width
                title: Translation.tr("Password")
                error: root.tried && text === "" ? Translation.tr("Cannot connect. Make sure that the password is correct.") : ""
                onSubmitted: parent.send()
            }
            Row {
                anchors.right: parent.right
                spacing: 8
                SButton {
                    text: Translation.tr("Cancel")
                    borderShape: "capsule"
                    onTriggered: {
                        root.tried = false;
                        root.wifiNetwork.askingPassword = false;
                    }
                }
                SButton { text: Translation.tr("Connect"); buttonStyle: "borderedProminent"; borderShape: "capsule"; enabled: field.text !== ""; onTriggered: parent.parent.send() }
            }
        }
    }
    SButton { // Public Wi-Fi login page
        visible: root.open
        width: parent.width
        text: Translation.tr("Open the sign-in page of the network")
        borderShape: "capsule"
        onTriggered: {
            Network.openPublicWifiPortal();
            root.leaving();
        }
    }
}
