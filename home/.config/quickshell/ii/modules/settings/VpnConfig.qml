pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true
    property string askingUuid: ""

    ContentSection {
        title: Translation.tr("VPN configurations")
        icon: "vpn_key"
        Repeater {
            model: Vpn.connections
            DeviceRow {
                id: row
                required property var modelData
                readonly property bool busy: Vpn.busyUuid === modelData.uuid || modelData.state === "activating"
                active: modelData.active
                icon: "vpn_key"
                name: modelData.name
                error: Vpn.errorUuid === modelData.uuid
                status: error ? Vpn.error : busy ? (active ? Translation.tr("Disconnecting…") : Translation.tr("Connecting…")) : active ? Translation.tr("Connected") : modelData.type === "wireguard" ? "WireGuard" : Translation.tr("Not connected")

                StyledSwitch {
                    service: true
                    enabled: Vpn.busyUuid === ""
                    checked: row.active || row.busy
                    Accessible.name: row.name
                    onClicked: {
                        checked = Qt.binding(() => row.active || row.busy);
                        if (row.active) Vpn.disconnect(row.modelData.uuid);
                        else if (row.modelData.asksPassword) page.askingUuid = row.modelData.uuid;
                        else Vpn.connect(row.modelData.uuid, "");
                    }
                }
                below: PasswordPrompt {
                    visible: page.askingUuid === row.modelData.uuid
                    onAccepted: password => {
                        page.askingUuid = "";
                        Vpn.connect(row.modelData.uuid, password);
                    }
                    onCancelled: page.askingUuid = ""
                }
            }
        }
        StyledText {
            visible: Vpn.connections.length === 0
            Layout.leftMargin: 8
            text: Translation.tr("No configurations yet")
            color: Appearance.colors.colSubtext
        }
    }
    StyledText {
        visible: Vpn.errorUuid === "import"
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: Translation.tr("Couldn't import the file. %1").arg(Vpn.error)
        color: Appearance.colors.colError
    }
    RowLayout {
        Layout.alignment: Qt.AlignRight
        spacing: 6
        DialogButton {
            enabled: Vpn.busyUuid === ""
            buttonText: Translation.tr("Import file…")
            onClicked: fileDialog.open()
        }
        DialogButton {
            buttonText: Translation.tr("More options…")
            onClicked: Launch.command(["nm-connection-editor"], "")
        }
    }
    FileDialog {
        id: fileDialog
        title: Translation.tr("VPN configuration file")
        nameFilters: ["OpenVPN, WireGuard (*.ovpn *.conf)"]
        onAccepted: Vpn.importFile(decodeURIComponent(selectedFile.toString().replace(/^file:\/\//, "")))
    }
}
