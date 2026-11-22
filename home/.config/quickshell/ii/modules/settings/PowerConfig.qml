pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true

    function duration(seconds: real): string {
        const minutes = Math.round(seconds / 60);
        return minutes < 60 ? Translation.tr("%1 min").arg(minutes) : Translation.tr("%1 h %2 min").arg(Math.floor(minutes / 60)).arg(minutes % 60);
    }

    // What Quickshell's UPower doesn't have: cycles and the charge limit
    readonly property UPowerDevice battery: UPower.devices.values.find(device => device.isLaptopBattery) ?? null
    readonly property string batteryPath: battery ? `/org/freedesktop/UPower/devices/battery_${battery.nativePath.replace(/[^A-Za-z0-9_]/g, "_")}` : ""
    property var details: ({})
    Process {
        id: detailsProc
        function read(): void {
            if (!page.batteryPath) return;
            command = ["busctl", "--json=short", "call", "org.freedesktop.UPower", page.batteryPath, "org.freedesktop.DBus.Properties", "GetAll", "s", "org.freedesktop.UPower.Device"];
            running = true;
        }
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text) return;
                const values = JSON.parse(text).data[0], details = {};
                for (const key in values) details[key] = values[key].data;
                page.details = details;
            }
        }
    }
    onBatteryPathChanged: detailsProc.read()
    Component.onCompleted: detailsProc.read()
    Process {
        id: chargeProc
        property bool failed: false
        function call(args: list<string>): void {
            command = ["busctl", "call", "org.freedesktop.UPower", page.batteryPath, "org.freedesktop.UPower.Device", ...args];
            running = true;
        }
        onExited: exitCode => {
            failed = exitCode !== 0;
            detailsProc.read();
        }
    }

    // Idle timeouts, see scripts/hyprland/idle.py
    property var idle: ({}) // { lock, screen, sleep } in seconds, 0 is never
    Process {
        id: idleProc
        running: true
        command: [Quickshell.shellPath("scripts/hyprland/idle.py"), "get"]
        stdout: StdioCollector {
            onStreamFinished: if (text) page.idle = JSON.parse(text)
        }
    }
    Process {
        id: idleSetProc
        function set(what: string, seconds: int): void {
            command = [Quickshell.shellPath("scripts/hyprland/idle.py"), "set", what, `${seconds}`];
            running = true;
        }
        onExited: idleProc.running = true
    }
    function idleOptions(current: var): var {
        const times = [60, 120, 180, 300, 600, 900, 1200, 1800, 2700, 3600, 7200, 10800];
        if (current > 0 && !times.includes(current)) times.push(current);
        return [...times.sort((a, b) => a - b).map(seconds => ({
            displayName: seconds < 60 ? Translation.tr("%1 s").arg(seconds) : seconds % 3600 === 0 ? Translation.tr("%1 h").arg(seconds / 3600) : Translation.tr("%1 min").arg(Math.round(seconds / 60)),
            value: seconds
        })), { displayName: Translation.tr("Never"), value: 0 }];
    }
    component IdlePicker: SettingsPicker {
        required property string what
        visible: page.idle[what] !== undefined
        enabled: !idleSetProc.running
        options: page.idleOptions(page.idle[what])
        currentValue: page.idle[what]
        onSelected: newValue => idleSetProc.set(what, newValue)
    }

    ContentSection {
        title: Translation.tr("Battery")
        icon: "battery_android_full"
        visible: Battery.available
        DeviceRow {
            readonly property int state: UPower.displayDevice.state
            icon: state === UPowerDeviceState.Charging ? "battery_charging_full" : "battery_android_full"
            active: true
            name: `${Math.round(Battery.percentage * 100)}%`
            status: state === UPowerDeviceState.Charging ? (Battery.timeToFull > 0 ? Translation.tr("Charging, full in %1").arg(page.duration(Battery.timeToFull)) : Translation.tr("Charging"))
                : state === UPowerDeviceState.Discharging ? (Battery.timeToEmpty > 0 ? Translation.tr("On battery, %1 left").arg(page.duration(Battery.timeToEmpty)) : Translation.tr("On battery"))
                : state === UPowerDeviceState.FullyCharged ? Translation.tr("Fully charged")
                : UPower.onBattery ? Translation.tr("On battery") : Translation.tr("Plugged in, not charging")
        }
        DeviceRow {
            visible: Battery.health > 0
            icon: "ecg_heart"
            name: Translation.tr("Battery health: %1%").arg(Math.round(Battery.health))
            status: page.details.ChargeCycles > 0 ? Translation.tr("Charge cycles: %1. Health is the capacity left compared to a new battery").arg(page.details.ChargeCycles)
                : Translation.tr("The capacity left compared to a new battery")
        }
        SettingsOption {
            // search: ліміт заряду 80 обмеження збереження акумулятора conservation mode charge limit threshold care
            visible: page.details.ChargeThresholdSupported ?? false
            enabled: !chargeProc.running
            icon: "battery_saver"
            service: true
            label: Translation.tr("Limit charging")
            note: chargeProc.failed ? Translation.tr("Couldn't change the charge limit")
                : page.details.ChargeEndThreshold > 0 && page.details.ChargeEndThreshold < 100 ? Translation.tr("Stops at %1% so that the battery lasts more years").arg(page.details.ChargeEndThreshold)
                : Translation.tr("Stops before 100% so that the battery lasts more years. The laptop decides the exact level")
            value: page.details.ChargeThresholdEnabled ?? false
            onEdited: newValue => chargeProc.call(["EnableChargeThreshold", "b", `${newValue}`])
        }
        SettingsOption {
            // search: швидка зарядка rapid quick charge
            readonly property int fast: 8 // Bit of UPower's charge strategies
            visible: (page.details.ChargeStrategiesSupported & fast) !== 0
            enabled: !chargeProc.running && !page.details.ChargeThresholdEnabled
            icon: "bolt"
            service: true
            label: Translation.tr("Fast charging")
            note: page.details.ChargeThresholdEnabled ? Translation.tr("Not available while charging is limited") : Translation.tr("Charges sooner, but heats and wears the battery more")
            value: page.details.ChargeStrategy === fast
            onEdited: newValue => chargeProc.call(["SetChargeStrategy", "s", newValue ? "Fast" : "Standard"])
        }
    }

    ContentSection {
        title: Translation.tr("Battery history")
        visible: history.available
        BatteryHistory {
            // search: графік історія заряд розрядка скільки тримає акумулятор за добу тиждень chart graph usage day week
            id: history
            title: Translation.tr("Battery level")
            present: page.battery !== null
            duration: page.duration
        }
    }

    ContentSection {
        title: Translation.tr("Performance")
        icon: "speed"
        SettingsChoice {
            // search: профіль живлення економія продуктивність тихо вентилятор power saver balanced performance fan
            title: Translation.tr("Power mode")
            note: PowerProfiles.degradationReason === PerformanceDegradationReason.HighTemperature ? Translation.tr("Performance is reduced: the computer is hot")
                : PowerProfiles.degradationReason === PerformanceDegradationReason.LapDetected ? Translation.tr("Performance is reduced: the computer is on your lap")
                : ""
            currentValue: PowerProfiles.profile
            options: [
                { displayName: Translation.tr("Power saver"), icon: "energy_savings_leaf", value: PowerProfile.PowerSaver },
                { displayName: Translation.tr("Balanced"), icon: "airwave", value: PowerProfile.Balanced },
                ...(PowerProfiles.hasPerformanceProfile ? [{ displayName: Translation.tr("High performance"), icon: "local_fire_department", value: PowerProfile.Performance }] : [])
            ]
            onSelected: newValue => PowerProfiles.profile = newValue
        }
    }

    ContentSection {
        title: Translation.tr("When you're away")
        icon: "bedtime"
        IdlePicker {
            // search: блокування автоматично бездіяльність idle auto lock inactivity
            title: Translation.tr("Lock the screen after")
            note: Translation.tr("The screen is always locked before sleep")
            what: "lock"
        }
        IdlePicker {
            // search: вимкнути екран гасне монітор бездіяльність idle display off
            readonly property bool late: page.idle.sleep > 0 && (value === 0 || value >= page.idle.sleep)
            readonly property int value: page.idle.screen ?? 0
            title: Translation.tr("Turn off the display after")
            note: late ? Translation.tr("The computer goes to sleep earlier, so this has no effect") : ""
            what: "screen"
        }
        IdlePicker {
            // search: сон призупинити бездіяльність idle suspend sleep
            title: Translation.tr("Sleep after")
            note: Translation.tr("To stay awake for a while, use the “%1” quick toggle").arg(Translation.tr("Keep awake"))
            what: "sleep"
        }
    }

    ContentSection {
        title: Translation.tr("Battery alerts")
        icon: "warning"
        visible: Battery.available
        SettingsNumber {
            // search: попередження низький заряд розрядка low battery warning
            icon: "battery_android_2"
            label: Translation.tr("Low battery, %")
            from: 0
            to: 100
            stepSize: 5
            value: Config.options.battery.low
            onEdited: newValue => Config.options.battery.low = newValue
        }
        SettingsNumber {
            // search: критичний рівень попередження critical warning
            icon: "battery_android_alert"
            label: Translation.tr("Very low battery, %")
            note: Config.options.battery.critical >= Config.options.battery.low ? Translation.tr("Set it below the low battery level, or both alerts come together") : ""
            from: 0
            to: 100
            stepSize: 1
            value: Config.options.battery.critical
            onEdited: newValue => Config.options.battery.critical = newValue
        }
        SettingsOption {
            // search: повний заряд від'єднати зарядку unplug full warning
            readonly property int off: 101 // Never reached
            icon: "battery_android_full"
            label: Translation.tr("Alert when charged")
            note: Translation.tr("Reminds you to unplug the charger")
            value: Config.options.battery.full < off
            onEdited: newValue => Config.options.battery.full = newValue ? 95 : off
        }
        SettingsNumber {
            // search: повний заряд сповіщення full
            icon: "charger"
            label: Translation.tr("Charged level, %")
            shown: Config.options.battery.full <= 100
            from: 50
            to: 100
            stepSize: 5
            value: Math.min(100, Config.options.battery.full)
            onEdited: newValue => {
                if (shown) Config.options.battery.full = newValue;
            }
        }
        SettingsOption {
            // search: автоматичний сон призупинення розрядка suspend empty
            icon: "bedtime"
            label: Translation.tr("Sleep when the battery is almost empty")
            note: Translation.tr("Saves your work from a sudden shutdown")
            value: Config.options.battery.automaticSuspend
            onEdited: newValue => Config.options.battery.automaticSuspend = newValue
        }
        SettingsNumber {
            // search: рівень сну автоматичний suspend level
            icon: "battery_android_0"
            label: Translation.tr("Sleep at, %")
            shown: Config.options.battery.automaticSuspend
            from: 1
            to: 50
            stepSize: 1
            value: Config.options.battery.suspend
            onEdited: newValue => Config.options.battery.suspend = newValue
        }
        SettingsLink {
            // search: звук батареї sound
            icon: "volume_up"
            label: Translation.tr("Sounds for these events")
            page: "sound"
            target: Translation.tr("Battery sounds")
        }
    }
}
