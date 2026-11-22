pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.kit

ContentPage {
    id: page
    forceWidth: true

    // Noise suppression is a virtual microphone fed by a real one, see scripts/audio/noise_suppression.sh
    readonly property string cleanName: "ii-noise-source"
    readonly property bool clean: Audio.source?.name === cleanName
    readonly property list<var> microphones: Audio.inputDevices.filter(node => node.name !== cleanName)
    readonly property PwNode microphone: clean ? (microphones.find(node => node.name === Audio.source?.properties["ii.microphone"]) ?? null) : Audio.source
    // Without the level meters of this window and of the shell
    readonly property list<var> apps: Audio.inputAppNodes.filter(node => !node.name.startsWith("ii-noise-") && !/^quickshell/i.test(node.name) && !/^quickshell/i.test(Audio.appNodeDisplayName(node)))
    property bool cleanAvailable: false
    property bool cleanFailed: false

    Process {
        running: true
        command: [Quickshell.shellPath("scripts/audio/noise_suppression.sh"), "available"]
        onExited: exitCode => page.cleanAvailable = exitCode === 0
    }
    Process {
        id: cleanProc
        function set(on: bool, name: string): void {
            command = [Quickshell.shellPath("scripts/audio/noise_suppression.sh"), ...(on ? ["on", name, Translation.tr("Microphone without noise")] : ["off"])];
            page.cleanFailed = false;
            running = true;
        }
        onExited: exitCode => page.cleanFailed = exitCode !== 0
    }

    ContentSection {
        title: Translation.tr("Input")
        icon: "mic"
        SettingsPicker {
            // search: вхід гарнітура headset input
            title: Translation.tr("Input device")
            placeholder: Translation.tr("No devices")
            enabled: options.length > 0 && !cleanProc.running
            options: page.microphones.map(node => ({ displayName: Audio.friendlyDeviceName(node), value: node.id }))
            currentValue: page.microphone?.id
            onSelected: newValue => {
                const node = page.microphones.find(node => node.id === newValue);
                if (page.clean) cleanProc.set(true, node.name);
                else Audio.setDefaultSource(node);
            }
        }
        VolumeRow {
            id: inputVolume
            // search: гучність мікрофона чутливість вимкнути мікрофон mute sensitivity gain
            label: Translation.tr("Input volume")
            node: Audio.source
            icon: "mic"
            mutedIcon: "mic_off"
        }
        VolumeRow {
            id: rawVolume
            readonly property Reveal reveal: Reveal { row: rawVolume; shown: page.clean }
            label: Translation.tr("Volume before noise suppression")
            node: page.microphone
            icon: "mic"
            mutedIcon: "mic_off"
        }
        RowLayout { // Live level
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 10
            PwNodePeakMonitor {
                id: monitor
                node: Audio.source
                enabled: page.visible && !!Audio.source
            }
            MaterialSymbol {
                Layout.preferredWidth: 28
                horizontalAlignment: Text.AlignHCenter
                text: "graphic_eq"
                iconSize: 19
                color: Appearance.colors.colOnLayer1
            }
            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: Translation.tr("Input level")
                color: Appearance.colors.colOnLayer1
            }
            SLevelIndicator {
                id: meter
                // Loudness is heard logarithmically: -60 dB is an empty scale
                readonly property real level: Audio.source?.audio?.muted || !(monitor.peak > 0) ? 0 : Math.max(0, Math.min(1, 1 + 20 * Math.log10(monitor.peak) / 60))
                property real shown: 0
                onLevelChanged: if (level > shown) shown = level
                Timer { // Rises at once, falls smoothly
                    interval: 50
                    repeat: true
                    running: meter.shown > meter.level
                    onTriggered: meter.shown = Math.max(meter.level, meter.shown - 0.04)
                }
                Layout.preferredWidth: inputVolume.sliderWidth
                label: Translation.tr("Input level")
                to: 24
                value: Math.round(shown * to)
                criticalValue: 23
                tiered: true
                tint: Theme.accent
            }
            Item { Layout.preferredWidth: 44 }
        }
        RowLayout {
            id: test
            property string phase
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 10
            Process {
                id: testProc
                command: [Quickshell.shellPath("scripts/audio/mic_test.sh")]
                stdout: SplitParser {
                    onRead: line => test.phase = line
                }
                onExited: test.phase = ""
            }
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: Appearance.colors.colSubtext
                text: test.phase === "recording" ? Translation.tr("Speak now. The recording takes 3 seconds…")
                    : test.phase === "playing" ? Translation.tr("Playing the recording…")
                    : Translation.tr("Records 3 seconds and plays them. The shell does not keep the recording.")
            }
            SButton {
                // search: перевірка записати послухати check record listen
                text: Translation.tr("Test microphone")
                working: testProc.running
                enabled: !!Audio.source
                onTriggered: testProc.running = true
            }
        }
    }
    ContentSection {
        title: Translation.tr("Sound processing")
        icon: "noise_control_off"
        visible: page.cleanAvailable || EasyEffects.available
        SettingsOption {
            // search: шумозаглушення шумоподавлення фоновий шум чистий голос denoise background noise
            visible: page.cleanAvailable
            enabled: !cleanProc.running && !!page.microphone
            icon: "noise_control_on"
            service: true
            label: Translation.tr("Noise suppression")
            note: cleanProc.running ? Translation.tr("Applying…")
                : page.cleanFailed ? Translation.tr("Cannot change noise suppression")
                : Translation.tr("Removes constant noise, for example from a fan, in all apps. Start the call again to hear the change.")
            value: page.clean
            onEdited: newValue => cleanProc.set(newValue, page.microphone.name)
        }
        SettingsOption {
            // search: easyeffects ефекти еквалайзер equalizer
            visible: EasyEffects.available
            icon: "instant_mix"
            service: true
            label: "EasyEffects"
            note: Translation.tr("Uses your effect presets for sound and the microphone")
            value: EasyEffects.active
            onEdited: EasyEffects.toggle()
        }
    }
    ContentSection {
        title: Translation.tr("Apps that use the microphone")
        icon: "apps"
        Repeater {
            model: ScriptModel { values: page.apps }
            VolumeRow {
                required property var modelData
                node: modelData
                label: Audio.appNodeDisplayName(modelData)
                icon: "mic"
                mutedIcon: "mic_off"
            }
        }
        SettingsNote {
            visible: page.apps.length === 0
            text: Translation.tr("No app uses the microphone now")
        }
    }
}
