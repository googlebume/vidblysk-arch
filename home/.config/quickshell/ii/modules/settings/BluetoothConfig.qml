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
        status: busy ? "Зачекайте…" : !modelData?.paired ? "Не створено пару" : active ? (modelData.batteryAvailable ? `Під'єднано, заряд ${Math.round(modelData.battery * 100)}%` : "Під'єднано") : "Не під'єднано"

        DialogButton {
            visible: row.modelData?.paired ?? false
            buttonText: row.confirmForget ? "Точно забути?" : "Забути"
            onClicked: {
                if (row.confirmForget) row.modelData.forget();
                row.confirmForget = !row.confirmForget;
            }
            onActiveFocusChanged: if (!activeFocus) row.confirmForget = false
        }
        DialogButton {
            enabled: !row.busy
            buttonText: row.active ? "Від'єднати" : row.modelData?.paired ? "Під'єднати" : "Створити пару"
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
            text: page.adapter ? "Bluetooth" : "Адаптер Bluetooth не знайдено"
            value: page.adapter?.enabled ?? false
            onEdited: newValue => page.adapter.enabled = newValue
        }
        SettingsSwitch {
            visible: page.adapter?.enabled ?? false
            buttonIcon: "visibility"
            text: "Видимий для інших пристроїв"
            value: page.adapter?.discoverable ?? false
            onEdited: newValue => page.adapter.discoverable = newValue
        }
    }
    ContentSection {
        visible: (page.adapter?.enabled ?? false) && page.mine.length > 0
        title: "Мої пристрої"
        icon: "devices"
        Repeater {
            model: ScriptModel { values: page.mine }
            BluetoothRow {}
        }
    }
    ContentSection {
        visible: page.adapter?.enabled ?? false
        title: page.adapter?.discovering ? "Пристрої поруч: пошук…" : "Пристрої поруч"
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
            text: "Увімкніть на пристрої режим створення пари, і він з'явиться тут"
            color: Appearance.colors.colSubtext
        }
    }
    DialogButton {
        Layout.alignment: Qt.AlignRight
        buttonText: "Додаткові параметри…"
        onClicked: Launch.command(["blueman-manager"], "")
    }
}
