pragma ComponentBehavior: Bound
import qs.services
import qs.kit
import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell

/** Levels of the system. Volume, brightness and microphone are also changed here. */
WidgetContent {
    id: root
    readonly property var chosen: options.items ?? []
    readonly property var monitor: Brightness.getMonitorForScreen(root.QsWindow.window?.screen ?? null) ?? null
    function nameOf(kind: string): string { return WidgetKinds.namesOf("levels", "items", [kind]); }

    function settings(page: string): void { Quickshell.execDetached([`${Directories.scriptPath}/settings.sh`, page]); }
    function monitoring(): void { Launch.shell(Config.options.apps.taskManager); }

    // As WidgetLevels wants them
    readonly property var sources: !readOnly ? all : Object.keys(all).reduce((shown, kind) => Object.assign(shown, { [kind]: Object.assign({}, all[kind], { set: undefined, press: undefined, menu: undefined }) }), {})
    readonly property var all: ({
        volume: { name: nameOf("volume"), value: Audio.level(Audio.sink), icon: Audio.sink?.audio?.muted ? "volume_off" : "volume_up", tone: Theme.blue, ready: Audio.sink !== null, set: v => Audio.setLevel(Audio.sink, v), press: () => Audio.toggleMute(), menu: "audio", open: () => settings("sound") },
        brightness: { name: nameOf("brightness"), value: monitor?.brightness ?? 0, icon: "light_mode", tone: Theme.yellow, ready: monitor !== null, set: v => {
            if (Hyprsunset.gamma !== 100) Hyprsunset.setGamma(100); // Dimmed by the keys: the slider takes over
            monitor.setBrightness(v);
        }, open: () => settings("display") },
        mic: { name: nameOf("mic"), value: Audio.level(Audio.source), icon: Audio.source?.audio?.muted ? "mic_off" : "mic", tone: Theme.orange, ready: Audio.source !== null, set: v => Audio.setLevel(Audio.source, v), press: () => Audio.toggleMicMute(), menu: "mic", open: () => settings("microphone") },
        battery: { name: nameOf("battery"), lowIsBad: true, animates: true, value: Battery.percentage, icon: Battery.isCharging ? "bolt" : "battery_android_full", tone: Battery.isLowAndNotCharging ? Theme.red : Theme.green, ready: Battery.available, open: () => settings("power") },
        cpu: { name: nameOf("cpu"), value: ResourceUsage.cpuUsage, icon: "memory", tone: Theme.indigo, ready: true, open: monitoring },
        memory: { name: nameOf("memory"), value: ResourceUsage.memoryUsedPercentage, icon: "memory_alt", tone: Theme.purple, ready: true, open: monitoring },
        swap: { name: nameOf("swap"), value: ResourceUsage.swapUsedPercentage, icon: "swap_horiz", tone: Theme.pink, ready: ResourceUsage.swapTotal > 1, open: monitoring }
    })

    summary: levels.shown.filter(kind => sources[kind].ready).map(kind => `${sources[kind].name} ${Math.round(sources[kind].value * 100)} %`).join(", ")

    SText {
        visible: levels.count === 0
        anchors.centerIn: parent
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: Translation.tr("Nothing is chosen to show")
        color: root.secondary
    }
    fluid: levels.tall
    clickable: levels.count > 0
    onClicked: levels.openAt(clickedAt.x, clickedAt.y) // It fills the widget
    WidgetLevels {
        id: levels
        anchors.fill: parent
        widget: root
        wanted: root.chosen
        sources: root.sources
        shape: root.options.shape ?? "slider"
        glass: root.options.glass ?? false
        color: root.options.color ?? "accent"
        percents: root.options.percents ?? true
        extras: root.options.slider ?? []
    }
}
