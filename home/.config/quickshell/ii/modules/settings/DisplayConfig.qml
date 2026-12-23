pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true
    readonly property var night: Config.options.light.night

    // Brightness, dimming and night light belong to the running shell, which is another process
    Item {
        id: shell
        visible: false
        property var state: null // { nightLight, gamma, brightness: { <output>: 0..1 } }
        property bool available: true
        property var queue: ({}) // Only the last value of each kind matters while a slider moves
        function send(name: string, args: var): void {
            queue[[name, ...args.slice(0, -1)].join(" ")] = [name, ...args.map(arg => `${arg}`)];
            next();
        }
        function next(): void {
            const key = Object.keys(queue)[0];
            if (key === undefined || sendProc.running) return;
            const call = queue[key];
            delete queue[key];
            sendProc.command = [...base, ...call];
            sendProc.running = true;
        }
        readonly property list<string> base: ["qs", "-p", Quickshell.shellPath("shell.qml"), "ipc", "call", "display"]
        function setBrightness(screen: string, value: real): void {
            state = Object.assign({}, state, { brightness: Object.assign({}, state.brightness, { [screen]: value }) });
            send("brightness", [screen, value]);
        }
        function setGamma(value: int): void {
            state = Object.assign({}, state, { gamma: value });
            send("gamma", [value]);
        }
        function setNightLight(value: bool): void {
            state = Object.assign({}, state, { nightLight: value });
            send("nightLight", [value]);
        }
        Process {
            id: sendProc
            onExited: shell.next()
        }
        Process {
            id: stateProc
            command: [...shell.base, "state"]
            stdout: StdioCollector { id: stateText }
            onExited: exitCode => {
                shell.available = exitCode === 0;
                if (exitCode !== 0 || sendProc.running) return;
                const text = stateText.text.trim();
                if (text !== JSON.stringify(shell.state)) shell.state = JSON.parse(text);
            }
        }
        Timer { // The quick toggles and the keys change it too
            interval: 1500
            repeat: true
            running: page.visible
            triggeredOnStart: true
            onTriggered: if (!sendProc.running) stateProc.running = true
        }
    }

    // Screens as Hyprland sees them
    property list<var> monitors: []
    Process {
        id: monitorsProc
        running: true
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.monitors = JSON.parse(text);
                } catch (e) {
                    console.warn(`[DisplayConfig] ${e}`);
                }
            }
        }
    }
    Timer {
        id: refresh
        interval: 300
        onTriggered: monitorsProc.running = true
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["configreloaded", "monitoraddedv2", "monitorremovedv2"].includes(event.name)) refresh.restart();
        }
    }
    function screenName(monitor: var): string {
        return /^(eDP|LVDS|DSI)/.test(monitor.name) ? Translation.tr("Built-in display") : `${monitor.make} ${monitor.model}`.trim() || monitor.name;
    }

    // New screen parameters are taken back by scripts/hyprland/monitors.py unless confirmed, with or without this window
    QtObject {
        id: trial
        readonly property string script: Quickshell.shellPath("scripts/hyprland/monitors.py")
        property bool expected: false
        property real until: 0
        property real now: 0
        readonly property bool pending: until > 0
        readonly property int seconds: Math.max(0, Math.ceil((until - now) / 1000))
        function start(output: string, changes: var): void {
            Quickshell.execDetached([script, "try", output, JSON.stringify(changes)]);
            expected = true;
            expectTimer.restart();
            page.contentY = 0;
        }
        function answer(keep: bool): void {
            Quickshell.execDetached([script, keep ? "keep" : "revert"]);
        }
    }
    Timer {
        id: expectTimer
        interval: 2000
        onTriggered: trial.expected = false
    }
    Timer {
        interval: 250
        repeat: true
        running: trial.expected || trial.pending
        onTriggered: trialFile.reload()
    }
    FileView {
        id: trialFile
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/ii-monitors-${Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")}.json`
        printErrors: false
        onLoaded: {
            trial.now = Date.now();
            trial.until = JSON.parse(text()).until;
            trial.expected = false;
        }
        onLoadFailed: trial.until = 0
    }

    ContentSection {
        title: Translation.tr("Keep these changes?")
        icon: "timer"
        visible: trial.pending
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            wrapMode: Text.WordWrap
            text: Translation.tr("The previous display settings return in %1 s").arg(trial.seconds)
            color: Appearance.colors.colOnLayer1
        }
        RowLayout {
            Layout.alignment: Qt.AlignRight
            Layout.rightMargin: 8
            spacing: 8
            DialogButton {
                buttonText: Translation.tr("Revert")
                onClicked: trial.answer(false)
            }
            DialogButton {
                buttonText: Translation.tr("Keep")
                primary: true
                onClicked: trial.answer(true)
            }
        }
    }

    ContentSection {
        title: Translation.tr("Brightness")
        icon: "light_mode"
        Repeater {
            model: Object.keys(shell.state?.brightness ?? {})
            SettingsSlider {
                id: brightnessRow
                // search: яскравість підсвітка світліше темніше backlight
                required property string modelData
                readonly property var monitor: page.monitors.find(m => m.name === modelData)
                icon: "light_mode"
                label: monitor ? page.screenName(monitor) : modelData
                enabled: shell.available
                value: (shell.state?.brightness[modelData] ?? 0) * 100
                onEdited: newValue => shell.setBrightness(modelData, newValue / 100)
            }
        }
        SettingsSlider {
            // search: гамма затемнення темніше мінімуму gamma dim dark
            icon: "brightness_4"
            label: Translation.tr("Extra dimming")
            note: shell.available ? Translation.tr("Makes the picture darker than the lowest brightness. Resets when you log in again")
                : Translation.tr("Unavailable while the desktop shell isn't running")
            enabled: shell.available && shell.state !== null
            from: 0
            to: 75 // Hyprsunset.gammaLowerLimit
            stepSize: 5
            value: 100 - (shell.state?.gamma ?? 100)
            onEdited: newValue => shell.setGamma(100 - newValue)
        }
    }

    ContentSection {
        title: Translation.tr("Night light")
        icon: "nightlight"
        SettingsOption {
            // search: нічне світло режим теплі кольори синє світло night shift blue light warm
            icon: "nightlight"
            service: true
            label: Translation.tr("On now")
            note: page.night.automatic ? Translation.tr("Until the next change by schedule") : ""
            enabled: shell.available && shell.state !== null
            value: shell.state?.nightLight ?? false
            onEdited: newValue => shell.setNightLight(newValue)
        }
        SettingsSlider {
            // search: колірна температура тепліше холодніше kelvin warmth color temperature
            icon: "thermostat"
            label: Translation.tr("Color temperature")
            note: Translation.tr("The lower the value, the warmer the picture")
            from: 2000
            to: 6000
            stepSize: 100
            format: v => `${Math.round(v)} K`
            value: page.night.colorTemperature < 6500 ? page.night.colorTemperature : 5000 // As in Hyprsunset
            onEdited: newValue => page.night.colorTemperature = newValue
        }
        SettingsOption {
            // search: автоматично розклад вечір захід automatic evening
            icon: "schedule"
            service: true
            label: Translation.tr("Turn on by schedule")
            value: page.night.automatic
            onEdited: newValue => page.night.automatic = newValue
        }
        SettingsField {
            // search: початок увечері start
            title: Translation.tr("Turns on at")
            enabled: page.night.automatic
            value: page.night.from
            check: page.checkTime
            onEdited: newValue => page.night.from = newValue
        }
        SettingsField {
            // search: кінець зранку end
            title: Translation.tr("Turns off at")
            enabled: page.night.automatic
            value: page.night.to
            check: page.checkTime
            onEdited: newValue => page.night.to = newValue
        }
    }
    function checkTime(text: string): string {
        return /^([01]\d|2[0-3]):[0-5]\d$/.test(text) ? "" : Translation.tr("Enter the time as 19:00");
    }

    ContentSection {
        title: Translation.tr("Bright flashes")
        icon: "flash_off"
        SettingsChoice {
            // search: антиспалах сліпить білий екран темна кімната anti-flashbang white shader
            title: Translation.tr("Dim bright content")
            note: Translation.tr("Darkens white pages at once. Colors become less accurate and the battery drains faster")
            currentValue: !HyprlandAntiFlashbangShader.enabled ? "off" : HyprlandAntiFlashbangShader.weak ? "weak" : "strong"
            options: [
                { displayName: Translation.tr("Off"), value: "off" },
                { displayName: Translation.tr("Weak"), value: "weak" },
                { displayName: Translation.tr("Strong"), value: "strong" }
            ]
            onSelected: newValue => {
                if (newValue === "off") HyprlandAntiFlashbangShader.disable();
                else if (newValue === "weak") HyprlandAntiFlashbangShader.enableWeak();
                else HyprlandAntiFlashbangShader.enable();
            }
        }
        SettingsOption {
            // search: антиспалах адаптивна яскравість anti-flashbang adaptive
            icon: "brightness_auto"
            label: Translation.tr("Adjust brightness to content")
            note: Translation.tr("Lowers the screen brightness when a bright window opens. Works with the dark theme, with a short delay")
            value: Config.options.light.antiFlashbang.enable
            onEdited: newValue => Config.options.light.antiFlashbang.enable = newValue
        }
    }

    Repeater {
        model: page.monitors
        ContentSection {
            id: screen
            required property var modelData
            readonly property string resolution: `${modelData.width}x${modelData.height}`
            // [{ size: "1920x1200", rate: "60.00" }]
            readonly property list<var> modes: modelData.availableModes.map(mode => {
                const [size, rate] = mode.replace(/Hz$/, "").split("@");
                return { size: size, rate: rate };
            })
            readonly property list<string> sizes: [...new Set(modes.map(mode => mode.size))]
            readonly property list<string> rates: [...new Set(modes.filter(mode => mode.size === resolution).map(mode => mode.rate))].sort((a, b) => b - a)
            readonly property string rate: rates.find(rate => Math.abs(rate - modelData.refreshRate) < 0.02) ?? ""
            // Hyprland counts scale in 1/120 and wants a whole number of logical pixels
            readonly property list<int> scales: {
                const long = Math.max(modelData.width, modelData.height), short = Math.min(modelData.width, modelData.height);
                const result = [];
                for (let k = 60; k <= 480; k++)
                    if (long * 120 % k === 0 && short * 120 % k === 0 && (k === 120 || (long * 120 / k >= 800 && short * 120 / k >= 480 && k >= 90))) result.push(k);
                return result;
            }
            readonly property bool turned: modelData.transform % 2 === 1
            function logical(k: int): string {
                const w = Math.round(modelData.width * 120 / k), h = Math.round(modelData.height * 120 / k);
                return turned ? `${h} × ${w}` : `${w} × ${h}`;
            }
            title: page.screenName(modelData)
            icon: "desktop_windows"
            enabled: !trial.pending && !trial.expected

            SettingsPicker {
                // search: масштаб збільшити розмір тексту інтерфейсу dpi zoom scaling
                title: Translation.tr("Scale")
                note: Translation.tr("Larger scale means larger text and less space")
                options: screen.scales.map(k => ({ displayName: `${Math.round(k / 1.2)}%  (${screen.logical(k)})`, value: k }))
                placeholder: `${Math.round(screen.modelData.scale * 100)}%`
                currentValue: screen.scales.find(k => Math.abs(k / 120 - screen.modelData.scale) < 0.006)
                onSelected: newValue => trial.start(screen.modelData.name, { scale: newValue / 120 })
            }
            SettingsPicker {
                // search: роздільність пікселі розширення pixels
                title: Translation.tr("Resolution")
                visible: screen.sizes.length > 1
                options: screen.sizes.map(size => ({ displayName: size.replace("x", " × "), value: size }))
                placeholder: screen.resolution.replace("x", " × ")
                currentValue: screen.resolution
                onSelected: newValue => {
                    const best = Math.max(...screen.modes.filter(mode => mode.size === newValue).map(mode => Number(mode.rate)));
                    // The scale may not fit the new size
                    const [w, h] = newValue.split("x").map(Number), k = Math.round(screen.modelData.scale * 120);
                    const fits = w * 120 % k === 0 && h * 120 % k === 0;
                    trial.start(screen.modelData.name, Object.assign({ mode: `${newValue}@${best.toFixed(2)}` }, fits ? {} : { scale: 1 }));
                }
            }
            SettingsPicker {
                // search: герцовка частота оновлення герц hz fps
                title: Translation.tr("Refresh rate")
                visible: screen.rates.length > 1
                options: screen.rates.map(rate => ({ displayName: Translation.tr("%1 Hz").arg(Number(rate)), value: rate }))
                currentValue: screen.rate
                onSelected: newValue => trial.start(screen.modelData.name, { mode: `${screen.resolution}@${newValue}` })
            }
            SettingsChoice {
                // search: поворот перевернути вертикально орієнтація rotate portrait landscape orientation
                title: Translation.tr("Rotation")
                currentValue: screen.modelData.transform
                options: [
                    { displayName: "0°", value: 0 },
                    { displayName: "90°", value: 1 },
                    { displayName: "180°", value: 2 },
                    { displayName: "270°", value: 3 }
                ]
                onSelected: newValue => trial.start(screen.modelData.name, { transform: newValue })
            }
        }
    }

    ContentSection {
        title: Translation.tr("All displays")
        icon: "monitor"
        SettingsChoice {
            // search: змінна частота оновлення адаптивна синхронізація freesync gsync adaptive sync
            readonly property bool capable: page.monitors.some(monitor => monitor.hardwareDetails?.vrrCapable)
            title: Translation.tr("Variable refresh rate (VRR)")
            note: capable ? Translation.tr("Smoother games and video. Some screens flicker with it") : Translation.tr("Connected displays don't support it")
            enabled: capable
            currentValue: vrr.value
            options: [
                { displayName: Translation.tr("Off"), value: 0 },
                { displayName: Translation.tr("In full screen"), value: 2 },
                { displayName: Translation.tr("Always"), value: 1 }
            ]
            onSelected: newValue => vrr.set(newValue)
        }
        SettingsLink {
            // search: кілька моніторів другий екран розташування nwg-displays multiple monitors second
            icon: "splitscreen_right"
            label: Translation.tr("Arrange displays")
            note: enabled ? Translation.tr("Where each screen is relative to the others") : Translation.tr("Connect a second display first")
            enabled: page.monitors.length > 1 && !trial.pending
            onClicked: Launch.command([trial.script, "arrange"], "")
        }
    }
    HyprOption {
        id: vrr
        key: "misc:vrr"
        fallback: 0
    }
}
