pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true

    property list<string> soundThemes: []
    Process {
        running: true
        command: ["bash", "-c", "cd /usr/share/sounds && for d in */stereo; do [ -d \"$d\" ] && echo \"${d%/stereo}\"; done"]
        stdout: StdioCollector {
            onStreamFinished: page.soundThemes = text.trim().split("\n").filter(name => name)
        }
    }

    ContentSection {
        title: Translation.tr("Output")
        icon: "volume_up"
        SettingsPicker {
            // search: вихід динаміки навушники колонки hdmi speakers headphones output
            title: Translation.tr("Output device")
            placeholder: Translation.tr("No devices")
            enabled: options.length > 0
            options: Audio.outputDevices.map(node => ({ displayName: Audio.friendlyDeviceName(node), value: node.id }))
            currentValue: Audio.sink?.id
            onSelected: newValue => Audio.setDefaultSink(Audio.outputDevices.find(node => node.id === newValue))
        }
        VolumeRow {
            // search: гучніше тихіше без звуку louder quieter mute
            label: Translation.tr("Volume")
            node: Audio.sink
        }
    }
    ContentSection {
        title: Translation.tr("App volume")
        icon: "apps"
        Repeater {
            model: ScriptModel { values: Audio.outputAppNodes }
            VolumeRow {
                required property var modelData
                node: modelData
                label: Audio.appNodeDisplayName(modelData)
            }
        }
        SettingsNote {
            visible: Audio.outputAppNodes.length === 0
            text: Translation.tr("No app plays sound now")
        }
    }
    ContentSection {
        title: Translation.tr("Hearing protection")
        icon: "hearing"
        SettingsOption {
            // search: захист вух обмеження гучності різкий earbang limit loud
            icon: "hearing"
            service: true
            label: Translation.tr("Prevent sudden loud sound")
            note: Translation.tr("Stops sudden increases and keeps the volume below the limit")
            value: Config.options.audio.protection.enable
            onEdited: newValue => Config.options.audio.protection.enable = newValue
        }
        SettingsSlider {
            // search: максимум межа maximum обмеження гучності
            icon: "vertical_align_top"
            label: Translation.tr("Volume limit")
            shown: Config.options.audio.protection.enable
            from: 10
            to: 154 // pavucontrol allows up to 153%
            stepSize: 1
            value: Config.options.audio.protection.maxAllowed
            onCommitted: newValue => Config.options.audio.protection.maxAllowed = newValue
        }
        SettingsSlider {
            // search: стрибок крок збільшення increment step стрибок гучності at once
            icon: "arrow_warm_up"
            label: Translation.tr("Largest increase in one step")
            shown: Config.options.audio.protection.enable
            from: 2
            to: 100
            stepSize: 2
            value: Config.options.audio.protection.maxAllowedIncrease
            onCommitted: newValue => Config.options.audio.protection.maxAllowedIncrease = newValue
        }
    }
    ContentSection {
        title: Translation.tr("Sound effects")
        icon: "notification_sound"
        SettingsOption {
            // search: акумулятор зарядка заряд charger sounds
            icon: "battery_android_full"
            label: Translation.tr("Battery sounds")
            note: Translation.tr("When you connect or disconnect the charger, and when the battery is low or full")
            value: Config.options.sounds.battery
            onEdited: newValue => Config.options.sounds.battery = newValue
        }
        SettingsOption {
            // search: помодоро таймер timer
            icon: "av_timer"
            label: Translation.tr("Pomodoro sound")
            note: Translation.tr("When it is time to work or to take a break")
            value: Config.options.sounds.pomodoro
            onEdited: newValue => Config.options.sounds.pomodoro = newValue
        }
        SettingsPicker {
            // search: звуки системи набір ocean freedesktop alert
            title: Translation.tr("Sound theme")
            shown: page.soundThemes.length > 1 && (Config.options.sounds.battery || Config.options.sounds.pomodoro)
            placeholder: Config.options.sounds.theme
            options: page.soundThemes.map(name => ({ displayName: name.charAt(0).toUpperCase() + name.slice(1), value: name }))
            currentValue: Config.options.sounds.theme
            onSelected: newValue => Config.options.sounds.theme = newValue
        }
    }
    ContentSection {
        title: Translation.tr("Other")
        icon: "tune"
        SettingsLink {
            // search: вхід запис input
            icon: "mic"
            label: Translation.tr("Microphone")
            page: "microphone"
        }
        SettingsLink {
            // search: pavucontrol баланс профіль порт канали balance profile port розширений мікшер advanced mixer
            icon: "tune"
            label: Translation.tr("More sound settings")
            note: Translation.tr("Balance of left and right, profiles and ports of devices")
            onClicked: Launch.command(["pavucontrol"], "")
        }
    }
}
