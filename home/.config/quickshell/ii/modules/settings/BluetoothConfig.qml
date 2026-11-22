pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.kit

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
        readonly property bool busy: modelData?.pairing || modelData?.state === BluetoothDeviceState.Connecting || modelData?.state === BluetoothDeviceState.Disconnecting
        active: modelData?.connected ?? false
        icon: Icons.getBluetoothDeviceMaterialSymbol(modelData?.icon || "")
        name: modelData?.name ?? ""
        status: busy ? Translation.tr("Wait…") : !modelData?.paired ? Translation.tr("Not paired") : active ? (modelData.batteryAvailable ? Translation.tr("Connected, battery %1%").arg(Math.round(modelData.battery * 100)) : Translation.tr("Connected")) : Translation.tr("Not connected")

        ConfirmButton {
            visible: row.modelData?.paired ?? false
            text: Translation.tr("Forget")
            question: Translation.tr("Forget “%1”?").arg(row.name)
            details: Translation.tr("To use this device again, you must pair it again.")
            onConfirmed: row.modelData.forget()
        }
        SButton {
            enabled: !row.busy
            intent: row.active ? "destructive" : ""
            text: row.active ? Translation.tr("Disconnect") : row.modelData?.paired ? Translation.tr("Connect") : Translation.tr("Pair")
            onTriggered: {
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
            id: visibleRow
            readonly property Reveal reveal: Reveal { row: visibleRow; shown: page.adapter?.enabled ?? false }
            buttonIcon: "visibility"
            service: true
            text: Translation.tr("Visible to other devices")
            value: page.adapter?.discoverable ?? false
            onEdited: newValue => page.adapter.discoverable = newValue
        }
    }
    ContentSection {
        shown: (page.adapter?.enabled ?? false) && page.mine.length > 0
        title: Translation.tr("My devices")
        icon: "devices"
        Repeater {
            model: ScriptModel { values: page.mine }
            BluetoothRow {}
        }
    }
    ContentSection {
        shown: page.adapter?.enabled ?? false
        title: page.adapter?.discovering ? Translation.tr("Devices near you: searching…") : Translation.tr("Devices near you")
        icon: "radar"
        Repeater {
            model: ScriptModel { values: page.nearby }
            BluetoothRow {}
        }
        SettingsWait {
            visible: page.nearby.length === 0
            text: Translation.tr("Turn on the pairing mode of the device. The device then appears here.")
        }
    }
    SButton {
        Layout.alignment: Qt.AlignRight
        // search: додаткові параметри options
        text: Translation.tr("More settings…")
        onTriggered: Launch.command(["blueman-manager"], "")
    }
}
