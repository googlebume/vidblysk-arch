pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true
    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property list<var> mine: [...BluetoothStatus.connectedDevices, ...BluetoothStatus.pairedButNotConnectedDevices]
    // Devices without a name only show an address, which helps nobody
    readonly property list<var> nearby: BluetoothStatus.unpairedDevices.filter(d => !/^([0-9A-Fa-f]{2}[-:]){5}[0-9A-Fa-f]{2}$/.test(d.name))
    property bool startedDiscovery: false

    function discover(on: bool) {
        if (!page.adapter?.enabled || page.adapter.discovering === on) return;
        page.adapter.discovering = on;
        page.startedDiscovery = on;
    }
    Component.onCompleted: discover(true)
    Component.onDestruction: if (page.startedDiscovery && page.adapter) page.adapter.discovering = false // Scanning costs battery
    Connections {
        target: page.adapter
        function onEnabledChanged() { page.discover(true); }
    }

    component BluetoothRow: DeviceRow {
        id: row
        required property BluetoothDevice modelData
        property bool confirmForget: false
        readonly property bool busy: modelData?.pairing || modelData?.state === BluetoothDeviceState.Connecting || modelData?.state === BluetoothDeviceState.Disconnecting
        active: modelData?.connected ?? false
        icon: Icons.getBluetoothDeviceMaterialSymbol(modelData?.icon || "")
        name: modelData?.name ?? ""
        status: busy ? Translation.tr("Please wait…") : !modelData?.paired ? Translation.tr("Not paired") : active ? (modelData.batteryAvailable ? Translation.tr("Connected, battery %1%").arg(Math.round(modelData.battery * 100)) : Translation.tr("Connected")) : Translation.tr("Not connected")

        DialogButton {
            visible: row.modelData?.paired ?? false
            buttonText: row.confirmForget ? Translation.tr("Really forget?") : Translation.tr("Forget")
            onClicked: {
                if (row.confirmForget) row.modelData.forget();
                row.confirmForget = !row.confirmForget;
            }
            onActiveFocusChanged: if (!activeFocus) row.confirmForget = false
        }
        DialogButton {
            enabled: !row.busy
            buttonText: row.active ? Translation.tr("Disconnect") : row.modelData?.paired ? Translation.tr("Connect") : Translation.tr("Pair")
            onClicked: {
                if (row.active) row.modelData.disconnect();
                else if (row.modelData.paired) row.modelData.connect();
                else row.modelData.pair();
            }
        }
    }

    ContentSection {
        title: "Bluetooth"
        icon: "bluetooth"
        SettingsSwitch {
            enabled: page.adapter !== null
            buttonIcon: "bluetooth"
            service: true
            text: page.adapter ? "Bluetooth" : Translation.tr("No Bluetooth adapter found")
            value: page.adapter?.enabled ?? false
            onEdited: newValue => page.adapter.enabled = newValue
        }
        SettingsSwitch {
            visible: page.adapter?.enabled ?? false
            buttonIcon: "visibility"
            service: true
            text: Translation.tr("Visible to other devices")
            value: page.adapter?.discoverable ?? false
            onEdited: newValue => page.adapter.discoverable = newValue
        }
    }
    ContentSection {
        visible: (page.adapter?.enabled ?? false) && page.mine.length > 0
        title: Translation.tr("My devices")
        icon: "devices"
        Repeater {
            model: ScriptModel { values: page.mine }
            BluetoothRow {}
        }
    }
    ContentSection {
        visible: page.adapter?.enabled ?? false
        title: page.adapter?.discovering ? Translation.tr("Nearby devices: searching…") : Translation.tr("Nearby devices")
        icon: "radar"
        Repeater {
            model: ScriptModel { values: page.nearby }
            BluetoothRow {}
        }
        StyledText {
            visible: page.nearby.length === 0
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: Translation.tr("Put the device in pairing mode and it will appear here")
            color: Appearance.colors.colSubtext
        }
    }
    DialogButton {
        Layout.alignment: Qt.AlignRight
        buttonText: Translation.tr("More options…")
        onClicked: Launch.command(["blueman-manager"], "")
    }
}
