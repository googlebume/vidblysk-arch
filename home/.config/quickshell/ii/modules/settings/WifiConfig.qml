pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.services.network
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true
    property list<string> savedNames: []
    readonly property list<var> others: Network.friendlyWifiNetworks.filter(n => !n.active)
    readonly property list<var> known: others.filter(n => savedNames.includes(n.ssid))
    readonly property list<var> unknown: others.filter(n => !savedNames.includes(n.ssid))

    Component.onCompleted: if (Network.wifiEnabled) Network.rescanWifi()

    Process {
        id: savedProc
        running: true
        command: ["nmcli", "-t", "-e", "no", "-f", "TYPE,NAME", "connection"]
        stdout: StdioCollector {
            onStreamFinished: page.savedNames = text.split("\n").filter(l => l.startsWith("802-11-wireless:")).map(l => l.slice(16))
        }
    }
    Process {
        id: forgetProc
        onExited: savedProc.running = true
    }
    Connections {
        target: Network
        function onActiveChanged() { savedProc.running = true; }
    }

    component NetworkRow: DeviceRow {
        id: row
        required property WifiAccessPoint modelData
        readonly property bool saved: page.savedNames.includes(modelData?.ssid ?? "")
        readonly property bool connecting: Network.wifiConnectTarget === modelData && !active
        readonly property int strength: modelData?.strength ?? 0
        property bool confirmForget: false
        active: modelData?.active ?? false
        icon: strength > 80 ? "signal_wifi_4_bar" : strength > 60 ? "network_wifi_3_bar" : strength > 40 ? "network_wifi_2_bar" : strength > 20 ? "network_wifi_1_bar" : "signal_wifi_0_bar"
        name: modelData?.ssid ?? ""
        status: connecting ? Translation.tr("Connecting…") : active ? Translation.tr("Connected") : modelData?.isSecure ? Translation.tr("Secured") : Translation.tr("Open network")

        DialogButton {
            visible: row.saved
            buttonText: row.confirmForget ? Translation.tr("Really forget?") : Translation.tr("Forget")
            onClicked: {
                if (row.confirmForget) forgetProc.exec(["nmcli", "connection", "delete", "id", row.modelData.ssid]);
                row.confirmForget = !row.confirmForget;
            }
            onActiveFocusChanged: if (!activeFocus) row.confirmForget = false
        }
        DialogButton {
            enabled: !Network.wifiConnecting
            visible: !(row.modelData?.askingPassword ?? false)
            buttonText: row.active ? Translation.tr("Disconnect") : Translation.tr("Connect")
            onClicked: row.active ? Network.disconnectWifiNetwork() : Network.connectToWifiNetwork(row.modelData)
        }
        below: PasswordPrompt {
            visible: row.modelData?.askingPassword ?? false
            onAccepted: password => Network.changePassword(row.modelData, password)
            onCancelled: row.modelData.askingPassword = false
        }
    }

    ContentSection {
        title: "Wi‑Fi"
        icon: "wifi"
        SettingsSwitch {
            buttonIcon: "wifi"
            service: true
            text: "Wi‑Fi"
            value: Network.wifiEnabled
            onEdited: newValue => Network.enableWifi(newValue)
        }
        Repeater {
            model: Network.wifiEnabled && Network.active ? [Network.active] : []
            NetworkRow {}
        }
    }
    ContentSection {
        visible: Network.wifiEnabled && page.known.length > 0
        title: Translation.tr("Known networks")
        icon: "bookmark"
        Repeater {
            model: ScriptModel { values: page.known }
            NetworkRow {}
        }
    }
    ContentSection {
        visible: Network.wifiEnabled
        title: Network.wifiScanning ? Translation.tr("Other networks: searching…") : Translation.tr("Other networks")
        icon: "travel_explore"
        Repeater {
            model: ScriptModel { values: page.unknown }
            NetworkRow {}
        }
        StyledText {
            visible: page.unknown.length === 0
            Layout.leftMargin: 8
            text: Network.wifiScanning || Network.friendlyWifiNetworks.length === 0 ? Translation.tr("Looking for networks nearby") : Translation.tr("No other networks nearby")
            color: Appearance.colors.colSubtext
        }
    }
    RowLayout {
        Layout.alignment: Qt.AlignRight
        spacing: 6
        DialogButton {
            enabled: Network.wifiEnabled && !Network.wifiScanning
            buttonText: Translation.tr("Refresh")
            onClicked: Network.rescanWifi()
        }
        DialogButton {
            buttonText: Translation.tr("More options…")
            onClicked: Launch.command(["nm-connection-editor"], "")
        }
    }
}
