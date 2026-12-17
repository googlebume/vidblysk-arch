pragma Singleton

import QtQuick
import qs
import qs.modules.common
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

/**
 * Simple hyprsunset service with automatic mode.
 * In theory we don't need this because hyprsunset has a config file, but it somehow doesn't work.
 * It should also be possible to control it via hyprctl, but it doesn't work consistently either so we're just killing and launching.
 */
Singleton {
    id: root
    signal gammaChangeAttempt()

    readonly property real gammaLowerLimit: 25

    property string from: Config.options?.light?.night?.from ?? "19:00" 
    property string to: Config.options?.light?.night?.to ?? "06:30"
    property bool automatic: Config.options?.light?.night?.automatic && (Config?.ready ?? true)
    readonly property int chosenTemperature: Config.options?.light?.night?.colorTemperature ?? 5000
    property int colorTemperature: chosenTemperature < defaultColorTemperature ? chosenTemperature : 5000 // Neutral would look as if it didn't turn on
    property int defaultColorTemperature: 6500 // локально: «вимкнено» = нейтральні 6500K, як у ~/.config/hypr/hyprsunset.conf
    property int gamma: 100
    property bool shouldBeOn
    property bool firstEvaluation: true
    property bool temperatureActive: false

    property int fromHour: Number(from.split(":")[0])
    property int fromMinute: Number(from.split(":")[1])
    property int toHour: Number(to.split(":")[0])
    property int toMinute: Number(to.split(":")[1])

    property int clockHour: DateTime.clock.hours
    property int clockMinute: DateTime.clock.minutes

    property var manualActive
    property int manualActiveHour
    property int manualActiveMinute

    onClockMinuteChanged: reEvaluate()
    onAutomaticChanged: {
        root.manualActive = undefined;
        root.firstEvaluation = true;
        reEvaluate();
    }

    onFromChanged: Qt.callLater(root.scheduleChanged)
    onToChanged: Qt.callLater(root.scheduleChanged)
    function scheduleChanged() {
        root.manualActive = undefined;
        root.firstEvaluation = true;
        reEvaluate();
    }

    // The Settings window is another process: it shows and changes the state of this one
    IpcHandler {
        target: "display"
        function state(): string {
            const brightness = {};
            for (const monitor of Brightness.monitors) {
                if (!monitor.ready || isNaN(monitor.brightness)) continue;
                const builtIn = Brightness.monitors.length === 1 || /^(eDP|LVDS|DSI)/.test(monitor.screen.name);
                if (monitor.isDdc || builtIn) brightness[monitor.screen.name] = monitor.brightness; // Otherwise it's the value of the built-in panel
            }
            return JSON.stringify({ nightLight: root.temperatureActive, gamma: root.gamma, brightness: brightness });
        }
        function nightLight(active: bool): void {
            root.toggleTemperature(active);
        }
        function gamma(value: int): void {
            root.setGamma(value, true);
        }
        function brightness(screen: string, value: real): void {
            const monitor = Brightness.monitors.find(m => m.screen.name === screen);
            if (!monitor?.ready) return;
            monitor.ready = false; // No on-screen indicator, the slider is in front of the user
            monitor.setBrightness(value);
            monitor.ready = true;
        }
    }

    function inBetween(t, from, to) {
        if (from < to) {
            return (t >= from && t <= to);
        } else {
            // Wrapped around midnight
            return (t >= from || t <= to);
        }
    }

    function reEvaluate() {
        const t = clockHour * 60 + clockMinute;
        const from = fromHour * 60 + fromMinute;
        const to = toHour * 60 + toMinute;
        const manualActive = manualActiveHour * 60 + manualActiveMinute;

        if (root.manualActive !== undefined && (inBetween(from, manualActive, t) || inBetween(to, manualActive, t))) {
            root.manualActive = undefined;
        }
        root.shouldBeOn = inBetween(t, from, to);
        if (firstEvaluation) {
            firstEvaluation = false;
            root.ensureState();
        }
    }

    onShouldBeOnChanged: ensureState()
    function ensureState() {
        // console.log("[Hyprsunset] Ensuring state:", root.shouldBeOn, "Automatic mode:", root.automatic);
        if (!root.automatic || root.manualActive !== undefined)
            return;
        if (root.shouldBeOn) {
            root.enableTemperature();
        } else {
            root.disableTemperature();
        }
    }

    function startHyprsunset() {
        Quickshell.execDetached(["bash", "-c", `pidof hyprsunset || hyprsunset`]);
    }

    function load() {
        root.startHyprsunset();
        root.ensureState();
    }

    Timer {
        id: updateHyprsunset
        interval: 100
        repeat: false
        onTriggered: {
            root.ensureState();
            root.setGamma(root.gamma);
        }
    }

    function enableTemperature() {
        root.temperatureActive = true;

        // console.log("[Hyprsunset] Enabling");
        root.startHyprsunset();
        root.applyTemperature();
    }

    function disableTemperature() {
        root.temperatureActive = false;
        // console.log("[Hyprsunset] Disabling");
        root.applyTemperature();
    }

    function setGamma(gamma, quiet = false) {
        root.gamma = Math.max(root.gammaLowerLimit, Math.min(100, gamma));

        if (!quiet) root.gammaChangeAttempt();

        root.startHyprsunset();
        Qt.callLater(gammaProc.request);
    }

    function fetchState() {
        fetchProc.running = true;
    }

    Process {
        id: fetchProc
        running: true
        command: ["bash", "-c", "hyprctl hyprsunset temperature"]
        stdout: StdioCollector {
            id: stateCollector
            onStreamFinished: {
                const output = stateCollector.text.trim();
                if (output.length == 0 || output.startsWith("Couldn't"))
                    root.temperatureActive = false;
                else
                    root.temperatureActive = (output != root.defaultColorTemperature); // 6000 is the default when off
                // console.log("[Hyprsunset] Fetched state:", output, "->", root.temperatureActive);
            }
        }
    }

    Process { // The dimming outlives a restart of the shell
        running: true
        command: ["hyprctl", "hyprsunset", "gamma"]
        stdout: StdioCollector {
            onStreamFinished: {
                const gamma = parseFloat(text);
                if (gamma >= root.gammaLowerLimit && gamma <= 100) root.gamma = Math.round(gamma);
            }
        }
    }

    function toggleTemperature(active = undefined) {
        if (root.manualActive === undefined) {
            root.manualActive = root.temperatureActive;
            root.manualActiveHour = root.clockHour;
            root.manualActiveMinute = root.clockMinute;
        }

        root.manualActive = active !== undefined ? active : !root.manualActive;
        if (root.manualActive) {
            root.enableTemperature();
        } else {
            root.disableTemperature();
        }
    }

    onColorTemperatureChanged: if (root.temperatureActive) root.applyTemperature()
    function applyTemperature() {
        Qt.callLater(temperatureProc.request); // The command has the new value by then
    }

    // One at a time, so that while a slider moves an older value can't come last
    LiveProcess {
        id: temperatureProc
        command: ["hyprctl", "hyprsunset", "temperature", `${root.temperatureActive ? root.colorTemperature : root.defaultColorTemperature}`]
    }
    LiveProcess {
        id: gammaProc
        command: ["hyprctl", "hyprsunset", "gamma", `${root.gamma}`]
    }
}
