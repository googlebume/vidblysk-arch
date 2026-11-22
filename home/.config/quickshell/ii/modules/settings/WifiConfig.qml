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
import qs.kit

ContentPage {
    id: page
    forceWidth: true
    property list<string> savedNames: []
    readonly property list<var> others: Network.friendlyWifiNetworks.filter(n => !n.active)
    readonly property list<var> known: others.filter(n => savedNames.includes(n.ssid))
    readonly property bool looking: Network.wifiScanning || Network.friendlyWifiNetworks.length === 0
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
        active: modelData?.active ?? false
        icon: strength > 80 ? "signal_wifi_4_bar" : strength > 60 ? "network_wifi_3_bar" : strength > 40 ? "network_wifi_2_bar" : strength > 20 ? "network_wifi_1_bar" : "signal_wifi_0_bar"
        name: modelData?.ssid ?? ""
        status: connecting ? Translation.tr("Connecting…") : active ? Translation.tr("Connected") : modelData?.isSecure ? Translation.tr("Secured") : Translation.tr("Open network")

        ConfirmButton {
            visible: row.saved
            text: Translation.tr("Forget")
            question: Translation.tr("Forget the network “%1”?").arg(row.name)
            details: Translation.tr("To connect again, you must enter the password.")
            onConfirmed: forgetProc.exec(["nmcli", "connection", "delete", "id", row.modelData.ssid])
        }
        SButton {
            id: connectButton
            enabled: !Network.wifiConnecting
            intent: row.active ? "destructive" : ""
            text: row.active ? Translation.tr("Disconnect") : Translation.tr("Connect")
            onTriggered: row.active ? Network.disconnectWifiNetwork() : Network.connectToWifiNetwork(row.modelData)
        }
        below: PasswordPrompt {
            asked: row.modelData?.askingPassword ?? false
            name: row.name
            source: connectButton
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
        shown: Network.wifiEnabled && page.known.length > 0
        title: Translation.tr("Known networks")
        icon: "bookmark"
        Repeater {
            model: ScriptModel { values: page.known }
            NetworkRow {}
        }
    }
    ContentSection {
        shown: Network.wifiEnabled
        title: Network.wifiScanning ? Translation.tr("Other networks: searching…") : Translation.tr("Other networks")
        icon: "travel_explore"
        Repeater {
            model: ScriptModel { values: page.unknown }
            NetworkRow {}
        }
        SettingsWait {
            visible: page.unknown.length === 0 && page.looking
            text: Translation.tr("Searching for networks near you")
        }
        SettingsNote {
            visible: page.unknown.length === 0 && !page.looking
            text: Translation.tr("There are no other networks near you")
        }
    }
    RowLayout {
        Layout.alignment: Qt.AlignRight
        spacing: 6
        SButton {
            enabled: Network.wifiEnabled && !Network.wifiScanning
            text: Translation.tr("Refresh")
            onTriggered: Network.rescanWifi()
        }
        SButton {
            // search: додаткові параметри options
            text: Translation.tr("More settings…")
            onTriggered: Launch.command(["nm-connection-editor"], "")
        }
    }
}
