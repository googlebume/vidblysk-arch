import qs.kit
import qs.modules.common
import qs.modules.common.functions
import qs.modules.ii.sidebarRight
import qs.services
import QtQuick

DialogRow {
    id: root
    required property var device
    readonly property bool paired: device?.paired ?? false
    readonly property bool connected: device?.connected ?? false

    icon: Icons.getBluetoothDeviceMaterialSymbol(device?.icon || "")
    title: device?.name || Translation.tr("Unknown device")
    status: {
        if (!paired) return connected ? Translation.tr("Connected") : "";
        const state = connected ? Translation.tr("Connected") : Translation.tr("Paired");
        return device?.batteryAvailable ? `${state} • ${Math.round(device.battery * 100)}%` : state;
    }
    selected: connected
    working: (device?.pairing ?? false) || device?.state === 2 || device?.state === 3 // Connecting, disconnecting
    expandable: true
    onClicked: expanded = !expanded

    Row {
        anchors.right: parent.right
        spacing: 8
        SButton {
            text: root.paired ? Translation.tr("Forget") : Translation.tr("Connect automatically")
            buttonRole: root.paired ? "destructive" : ""
            borderShape: "capsule"
            onTriggered: root.paired ? root.device?.forget() : root.device?.pair()
        }
        SButton {
            text: root.connected ? Translation.tr("Disconnect") : Translation.tr("Connect")
            buttonStyle: "borderedProminent"
            borderShape: "capsule"
            enabled: !root.working
            onTriggered: root.connected ? root.device?.disconnect() : root.device?.connect()
        }
    }
}
