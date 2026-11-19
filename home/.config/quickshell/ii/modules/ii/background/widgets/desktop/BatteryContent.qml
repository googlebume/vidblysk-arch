pragma ComponentBehavior: Bound
import qs.services
import qs.kit
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Services.UPower

/** Charge of the laptop. In the medium size also of the Bluetooth devices, and in the free rows how long it lasts and how worn it is. */
WidgetContent {
    id: root
    readonly property bool medium: size === "medium"
    readonly property int charge: Math.round(Battery.percentage * 100)
    readonly property bool low: Battery.isLowAndNotCharging
    readonly property string state: Battery.isCharging ? Translation.tr("Charging")
        : low ? Translation.tr("Low charge")
        : Battery.chargeState === UPowerDeviceState.FullyCharged ? Translation.tr("Charged")
        : Battery.isPluggedIn ? Translation.tr("Not charging") : Translation.tr("On battery")
    readonly property real iconSize: Math.round(20 * Math.max(1, Theme.textScale)) // As in the other widgets: each other size is another copy of the big font in memory

    // The emptiest first: there is room for three
    readonly property var devices: medium && options.bluetooth ? BluetoothStatus.connectedDevices.filter(d => d.batteryAvailable).sort((a, b) => a.battery - b.battery) : []
    readonly property var details: {
        if (!Battery.available) return [];
        const time = Battery.isCharging ? Battery.timeToFull : Battery.timeToEmpty;
        return [
            time > 0 ? { name: Battery.isCharging ? Translation.tr("Until full") : Translation.tr("Time left"), value: duration(time) } : null,
            Battery.health > 0 ? { name: Translation.tr("Battery health"), value: `${Math.round(Battery.health)} %` } : null,
            Math.abs(Battery.energyRate) >= 0.1 ? { name: Translation.tr("Consumption"), value: Translation.tr("%1 W").arg(Math.abs(Battery.energyRate).toLocaleString(Qt.locale(Translation.languageCode), "f", 1)) } : null
        ].filter(row => row !== null);
    }
    readonly property var rows: [
        ...devices.map(d => ({ name: d.name || Translation.tr("Unknown device"), icon: Icons.getBluetoothDeviceMaterialSymbol(d.icon || ""), part: d.battery, value: `${Math.round(d.battery * 100)} %` })),
        ...details
    ].slice(0, 3)

    function duration(seconds: real): string {
        const minutes = Math.max(1, Math.round(seconds / 60));
        return minutes < 60 ? Translation.tr("%1 min").arg(minutes) : Translation.tr("%1 h %2 min").arg(Math.floor(minutes / 60)).arg(minutes % 60);
    }
    function tone(part: real, isLow: bool): color { return !isLow ? Theme.green : part <= Config.options.battery.critical / 100 ? Theme.red : Theme.orange; }

    summary: [Battery.available ? `${charge} %, ${state}` : Translation.tr("No battery"), ...(medium ? rows.map(row => `${row.name} ${row.value}`) : [])].join(", ")
    clickable: Battery.available
    onClicked: Quickshell.execDetached([`${Directories.scriptPath}/settings.sh`, "power"])

    WidgetNotice { visible: !Battery.available && root.rows.length === 0; widget: root; icon: "battery_android_question"; title: Translation.tr("No battery") }
    Item { // The laptop, the same in both sizes
        id: laptop
        visible: Battery.available
        width: Math.min(root.width, root.height)
        height: root.height
        SText {
            width: parent.width
            text: root.state
            style: "title3"
            emphasized: true
            elide: Text.ElideRight
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: root.smallText
        }
        WidgetIndicator {
            id: meter
            anchors.bottom: parent.bottom
            width: round ? implicitWidth : parent.width
            shape: root.options.shape
            big: true
            glass: root.options.glass
            widget: root
            animates: true
            label: `${Translation.tr("Battery")}, ${root.charge} %`
            value: root.charge / 100
            tint: root.tone(Battery.percentage, root.low)
            SText {
                visible: meter.round
                anchors.centerIn: parent
                width: parent.width * 0.74
                horizontalAlignment: Text.AlignHCenter
                text: `${root.charge} %`
                font { pixelSize: Math.round(parent.width * 0.27); features: ({ tnum: 1 }) }
                weight: 600
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: root.smallText
            }
        }
        SText {
            visible: !meter.round
            anchors { left: parent.left; leftMargin: -2; bottom: meter.top; bottomMargin: 6 }
            text: `${root.charge} %`
            style: "largeTitle"
            font.features: ({ tnum: 1 })
            weight: 600
        }
        SIcon {
            anchors { right: parent.right; bottom: meter.round ? parent.bottom : meter.top; bottomMargin: meter.round ? 0 : 16 }
            name: Battery.isCharging ? "bolt" : root.low ? "battery_alert" : Battery.isPluggedIn || Battery.chargeState === UPowerDeviceState.FullyCharged ? "power" : "computer"
            size: root.iconSize
            filled: true
            renderType: Text.NativeRendering
        }
    }
    Loader {
        active: root.medium
        anchors { left: laptop.visible ? laptop.right : parent.left; leftMargin: laptop.visible ? root.margin : 0; right: parent.right; verticalCenter: parent.verticalCenter }
        sourceComponent: Column {
            spacing: Math.round(12 * Theme.textScale)
            Repeater {
                model: root.rows.length // Not the rows: they are new with every number
                Column {
                    id: line
                    required property int index
                    readonly property var row: root.rows[index] ?? null
                    readonly property bool isDevice: row?.part !== undefined
                    width: parent.width
                    spacing: Math.round(2 * Theme.textScale)
                    Item {
                        width: parent.width
                        height: line.isDevice ? Math.max(name.height, symbol.height) : name.height
                        SIcon { id: symbol; visible: line.isDevice; anchors.verticalCenter: parent.verticalCenter; name: line.row?.icon ?? "bluetooth"; size: root.iconSize; filled: true; renderType: Text.NativeRendering }
                        SText {
                            id: name
                            anchors { left: line.isDevice ? symbol.right : parent.left; leftMargin: line.isDevice ? 6 : 0; right: number.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                            text: line.row?.name ?? ""
                            elide: Text.ElideRight
                            color: root.secondary
                        }
                        SText { id: number; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: line.row?.value ?? ""; emphasized: true; font.features: ({ tnum: 1 }) }
                    }
                    WidgetIndicator {
                        readonly property bool low: value <= Config.options.battery.low / 100
                        visible: line.isDevice
                        width: parent.width
                        shape: root.options.shape === "cells" ? "cells" : "bar"
                        value: line.row?.part ?? 0
                        glass: root.options.glass
                        widget: root
                        tint: root.tone(value, low)
                        label: line.row?.name ?? ""
                    }
                }
            }
        }
    }
}
