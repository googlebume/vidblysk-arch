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

    readonly property var options: [kbLayout, kbVariant, kbOptions, numLock, repeatDelay, repeatRate]
    readonly property list<string> keys: options.map(option => option.key)
    HyprOption { id: kbLayout; key: "input:kb_layout"; fallback: "us" }
    HyprOption { id: kbVariant; key: "input:kb_variant"; fallback: "" }
    HyprOption { id: kbOptions; key: "input:kb_options"; fallback: "" }
    HyprOption { id: numLock; key: "input:numlock_by_default"; fallback: false }
    HyprOption { id: repeatDelay; key: "input:repeat_delay"; fallback: 600 }
    HyprOption { id: repeatRate; key: "input:repeat_rate"; fallback: 25 }

    function words(option: HyprOption): list<string> { // Hyprland calls an empty string "[[EMPTY]]"
        return option.value === "[[EMPTY]]" ? [] : String(option.value ?? "").split(",").map(word => word.trim());
    }

    // Layouts

    readonly property int maxLayouts: 4 // XKB can't hold more
    readonly property list<var> layouts: {
        const variants = words(kbVariant);
        return words(kbLayout).map((layout, i) => ({ layout: layout, variant: variants[i] ?? "" })).filter(item => item.layout);
    }
    property list<var> available: [] // { layout, variant, name, english }
    function setLayouts(list: var): void {
        if (list.length === 0 || !isLatin(list[0])) return;
        const variants = list.map(item => item.variant);
        HyprSettings.setMany({
            "input:kb_layout": list.map(item => item.layout).join(","),
            "input:kb_variant": variants.some(variant => variant) ? variants.join(",") : ""
        });
    }
    function layoutName(item: var): string {
        return available.find(other => same(other, item))?.name ?? (item.variant ? `${item.layout} (${item.variant})` : item.layout);
    }
    function same(a: var, b: var): bool {
        return a.layout === b.layout && a.variant === b.variant;
    }
    // Shortcuts are read by the first layout, and the password is typed in a Latin one: the first has to have a to z.
    // Found by compiling each layout with xkbcli
    readonly property var nonLatin: "et am ara eg iq ma sy az bd by brai bg mm af mv bt ge gr il in kz kh kg la mk my mn np gn ir ru rs lk tj th tm ua pk uz".split(" ")
    function isLatin(item: var): bool {
        if (nonLatin.includes(item.layout)) return /^(ku.*|french|rif|latin.*|eng|ruchey_en|cv_latin|alt|crh.*)$/.test(item.variant);
        return !/^(rus?|ru_.*|cyrillic.*|modern-cyr|geo|chr|ike|ogam|kana|swl|ber|ar|mon_.*|tib.*|ug|veqilharxhi|javanese|pegon-.*|melayu-.*|.*-bay)$/.test(item.variant);
    }
    function without(index: int): var {
        return layouts.filter((item, i) => i !== index);
    }
    function movedUp(index: int): var {
        const list = [...layouts];
        list.splice(index - 1, 0, list.splice(index, 1)[0]);
        return list;
    }
    readonly property list<var> found: {
        const typed = layoutSearch.text.toLowerCase().trim();
        if (!typed) return [];
        const score = item => item.layout === typed ? 0 : item.name.toLowerCase().startsWith(typed) || item.english.toLowerCase().startsWith(typed) ? 1
            : item.name.toLowerCase().includes(typed) || item.english.toLowerCase().includes(typed) ? 2 : -1;
        let rows = available.map(item => ({ item: item, score: score(item) })).filter(row => row.score >= 0)
            .sort((a, b) => a.score - b.score || a.item.name.length - b.item.name.length).map(row => row.item);
        if (rows.length === 0 && Config.options.search.sloppy) rows = Levendist.search(available, typed, item => `${item.name} ${item.english}`);
        return rows.filter(row => !layouts.some(item => same(item, row))).slice(0, 6);
    }
    Connections {
        target: Translation
        function onLanguageCodeChanged() {
            layoutsProc.running = false;
            layoutsProc.running = true;
        }
    }
    Process {
        id: layoutsProc
        running: true
        command: [Quickshell.shellPath("scripts/hyprland/keyboard_layouts.py"), Translation.languageCode]
        stdout: StdioCollector {
            onStreamFinished: if (text) page.available = JSON.parse(text)
        }
    }

    // XKB options. Those the page doesn't know stay as they are

    readonly property list<string> xkbOptions: words(kbOptions).filter(option => option)
    function isSwitch(option: string): bool {
        return option.startsWith("grp:");
    }
    function isCaps(option: string): bool {
        return option.startsWith("caps:") || option === "ctrl:nocaps" || option === "ctrl:swapcaps";
    }
    readonly property string switchOption: xkbOptions.find(isSwitch) ?? ""
    readonly property string capsOption: xkbOptions.find(isCaps) ?? ""
    readonly property bool capsSwitches: switchOption === "grp:caps_toggle"
    function replaceOption(old: var, option: string): void {
        // Caps Lock can't both switch layouts and do something else
        const kept = xkbOptions.filter(other => !old(other) && !(option === "grp:caps_toggle" && isCaps(other)));
        kbOptions.set((option ? [...kept, option] : kept).join(","));
    }
    function withCurrent(choices: var, current: string): var {
        return choices.some(choice => choice.value === current) || !current ? choices : [...choices, { displayName: Translation.tr("Other: %1").arg(current), value: current }];
    }

    // Lights of the keyboard, also changed by its own keys

    property var leds: ({}) // name: { value, max }
    readonly property string backlight: Object.keys(leds).find(name => name.endsWith("kbd_backlight")) ?? ""
    readonly property string fnLock: Object.keys(leds).find(name => name.endsWith("::fnlock")) ?? ""
    function setLed(name: string, value: int): void {
        ledWriter.command = ["brightnessctl", "--quiet", "--class=leds", `--device=${name}`, "set", String(value)];
        ledWriter.running = true;
    }
    Process {
        id: ledWriter
        onExited: ledReader.running = true
    }
    Process {
        id: ledReader
        command: ["bash", "-c", "cd /sys/class/leds && for led in *kbd_backlight *::fnlock; do [ -e $led ] && echo $led $(<$led/brightness) $(<$led/max_brightness); done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = text.trim().split("\n").filter(line => line).map(line => line.split(" "));
                const leds = {}; // Object.fromEntries doesn't exist in QML
                for (const [name, value, max] of rows) leds[name] = { value: Number(value), max: Number(max) };
                if (JSON.stringify(leds) !== JSON.stringify(page.leds)) page.leds = leds;
            }
        }
    }
    Timer {
        interval: 1500
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!ledWriter.running) ledReader.running = true
    }

    component SymbolButton: RippleButton {
        id: symbolButton
        property string symbol
        property string name
        implicitWidth: 28
        implicitHeight: 28
        padding: 0
        buttonRadius: 14
        opacity: enabled ? 1 : 0.3
        Accessible.name: name
        contentItem: MaterialSymbol {
            horizontalAlignment: Text.AlignHCenter
            text: symbolButton.symbol
            iconSize: 18
            color: Appearance.colors.colOnLayer1
        }
        StyledToolTip {
            text: symbolButton.name
        }
    }

    ContentSection {
        title: Translation.tr("Layouts")
        icon: "language"
        Repeater {
            model: page.layouts
            DeviceRow {
                id: layoutRow
                required property var modelData
                required property int index
                icon: "keyboard"
                active: index === 0
                name: page.layoutName(modelData)
                status: index === 0 ? Translation.tr("Active after login, used for keyboard shortcuts") : ""
                SymbolButton {
                    visible: layoutRow.index > 0
                    enabled: layoutRow.index > 1 || page.isLatin(layoutRow.modelData)
                    symbol: "arrow_upward"
                    name: Translation.tr("Move up")
                    onClicked: page.setLayouts(page.movedUp(layoutRow.index))
                }
                SymbolButton {
                    readonly property var rest: page.without(layoutRow.index)
                    enabled: rest.length > 0 && page.isLatin(rest[0])
                    symbol: "delete"
                    name: Translation.tr("Remove")
                    onClicked: page.setLayouts(rest)
                }
            }
        }
        SettingsNote {
            text: page.layouts.length > 0 && !page.isLatin(page.layouts[0])
                ? Translation.tr("The first layout isn't Latin, so shortcuts with letters don't work. Put a Latin one first, for example English.")
                : Translation.tr("A Latin layout always stays first: shortcuts and typing your password depend on it")
            color: page.layouts.length > 0 && !page.isLatin(page.layouts[0]) ? Appearance.colors.colError : Appearance.colors.colSubtext
        }
        ContentSubsection {
            // search: мова введення нова розкладка add keyboard layout language українська англійська
            title: Translation.tr("Add a layout")
            note: page.layouts.length >= page.maxLayouts ? Translation.tr("You can have up to four layouts")
                : layoutSearch.text.trim() && page.available.length > 0 && page.found.length === 0 ? Translation.tr("Nothing found") : ""
            MaterialTextField {
                id: layoutSearch
                enabled: page.layouts.length < page.maxLayouts
                opacity: enabled ? 1 : 0.4
                showLabel: false
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                placeholderText: Translation.tr("Language or country")
                Accessible.name: Translation.tr("Search layouts")
                Keys.onEscapePressed: event => {
                    event.accepted = text.length > 0;
                    clear();
                }
            }
        }
        Repeater {
            model: page.layouts.length < page.maxLayouts ? page.found : []
            DeviceRow {
                id: foundRow
                required property var modelData
                icon: "add"
                name: modelData.name
                status: modelData.variant ? `${modelData.layout}, ${modelData.variant}` : modelData.layout
                DialogButton {
                    buttonText: Translation.tr("Add")
                    onClicked: {
                        const added = { layout: foundRow.modelData.layout, variant: foundRow.modelData.variant };
                        layoutSearch.clear();
                        // Repairs a list that starts with a non-Latin one
                        page.setLayouts(page.isLatin(page.layouts[0] ?? added) ? [...page.layouts, added] : [added, ...page.layouts]);
                    }
                }
            }
        }
        SettingsPicker {
            // search: зміна мови перемикання розкладки switch layout shortcut alt shift caps win space
            enabled: page.layouts.length > 1
            title: Translation.tr("Switch layouts with")
            note: enabled ? "" : Translation.tr("Needs at least two layouts")
            options: page.withCurrent([
                { displayName: "Alt + Shift", value: "grp:alt_shift_toggle" },
                { displayName: "Ctrl + Shift", value: "grp:ctrl_shift_toggle" },
                { displayName: Translation.tr("Super + Space"), value: "grp:win_space_toggle" },
                { displayName: Translation.tr("Alt + Space"), value: "grp:alt_space_toggle" },
                { displayName: "Caps Lock", value: "grp:caps_toggle" },
                { displayName: Translation.tr("Right Alt"), value: "grp:toggle" },
                { displayName: Translation.tr("Right Ctrl"), value: "grp:rctrl_toggle" },
                { displayName: Translation.tr("Both Shift keys"), value: "grp:shifts_toggle" }
            ], page.switchOption)
            currentValue: page.switchOption
            onSelected: newValue => page.replaceOption(page.isSwitch, newValue)
        }
    }

    ContentSection {
        title: Translation.tr("Keys")
        icon: "keyboard"
        SettingsPicker {
            // search: капслок caps lock escape ctrl
            enabled: !page.capsSwitches
            title: Translation.tr("Caps Lock key")
            note: enabled ? "" : Translation.tr("It switches layouts now")
            options: page.withCurrent([
                { displayName: Translation.tr("Capital letters"), value: "" },
                { displayName: Translation.tr("Acts as Esc"), value: "caps:escape" },
                { displayName: Translation.tr("Esc, capitals with Shift"), value: "caps:escape_shifted_capslock" },
                { displayName: Translation.tr("Acts as Ctrl"), value: "ctrl:nocaps" },
                { displayName: Translation.tr("Swapped with Ctrl"), value: "ctrl:swapcaps" },
                { displayName: Translation.tr("Acts as Backspace"), value: "caps:backspace" },
                { displayName: Translation.tr("Does nothing"), value: "caps:none" }
            ], page.capsOption)
            currentValue: page.capsOption
            onSelected: newValue => page.replaceOption(page.isCaps, newValue)
        }
        SettingsOption {
            // search: намлок цифрова клавіатура numlock numpad
            icon: "dialpad"
            label: Translation.tr("Num Lock on after login")
            note: Translation.tr("The number pad types digits right away")
            value: numLock.value
            onEdited: newValue => numLock.set(newValue)
        }
        SettingsOption {
            // search: фн лок функціональні клавіші fn lock f1 f12 function keys
            visible: page.fnLock.length > 0
            icon: "function"
            label: "Fn Lock"
            note: Translation.tr("Changes what the top row does without Fn: F1–F12 or brightness and volume. Same as Fn + Esc")
            value: (page.leds[page.fnLock]?.value ?? 0) > 0
            onEdited: newValue => page.setLed(page.fnLock, newValue ? 1 : 0)
        }
        SettingsChoice {
            // search: підсвічування клавіш keyboard backlight brightness light
            visible: page.backlight.length > 0
            title: Translation.tr("Keyboard backlight")
            options: (page.leds[page.backlight]?.max ?? 2) === 1
                ? [{ displayName: Translation.tr("Off"), value: 0 }, { displayName: Translation.tr("On"), value: 1 }]
                : [{ displayName: Translation.tr("Off"), value: 0 }, { displayName: Translation.tr("Dim"), value: Math.ceil((page.leds[page.backlight]?.max ?? 2) / 2) }, { displayName: Translation.tr("Bright"), value: page.leds[page.backlight]?.max ?? 2 }]
            currentValue: page.leds[page.backlight]?.value ?? 0
            onSelected: newValue => page.setLed(page.backlight, newValue)
        }
    }

    ContentSection {
        title: Translation.tr("Key repeat")
        icon: "repeat"
        SettingsSlider {
            // search: затримка повтору утримання клавіші repeat delay
            icon: "timer"
            label: Translation.tr("Delay until repeat")
            note: Translation.tr("How long to hold a key before it starts repeating")
            from: 150
            to: 1000
            stepSize: 50
            format: v => Translation.tr("%1 ms").arg(Math.round(v))
            value: repeatDelay.value
            onCommitted: newValue => repeatDelay.set(newValue)
        }
        SettingsSlider {
            // search: швидкість повтору repeat rate
            icon: "fast_forward"
            label: Translation.tr("Repeat rate")
            from: 5
            to: 80
            stepSize: 5
            format: v => Translation.tr("%1 / s").arg(Math.round(v))
            value: repeatRate.value
            onCommitted: newValue => repeatRate.set(newValue)
        }
        ContentSubsection {
            // search: перевірити тест test
            title: Translation.tr("Try it")
            MaterialTextField {
                showLabel: false
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                placeholderText: Translation.tr("Hold any key here")
                Accessible.name: Translation.tr("Test field")
            }
        }
    }

    ContentSection {
        title: Translation.tr("On-screen keyboard")
        icon: "keyboard_alt"
        SettingsOption {
            // search: віртуальна клавіатура osk on-screen keyboard pinned закріпити
            icon: "keep"
            label: Translation.tr("Pinned from the start")
            note: Translation.tr("Windows make room for it, so it covers nothing. You can also pin it with the button on the keyboard itself")
            value: Config.options.osk.pinnedOnStartup
            onEdited: newValue => Config.options.osk.pinnedOnStartup = newValue
        }
    }

    ContentSection {
        title: Translation.tr("Shortcut cheat sheet")
        icon: "help"
        SettingsPicker {
            // search: cheat sheet super key symbol windows значок
            title: Translation.tr("Super key symbol")
            options: [
                "󰖳", "", "󰨡", "", "󰌽", "󰣇", "", "", "",
                "", "", "󱄛", "", "", "", "⌘", "󰀲", "󰟍", ""
            ].map(symbol => ({ displayName: symbol, value: symbol }))
            currentValue: Config.options.cheatsheet.superKey
            onSelected: newValue => Config.options.cheatsheet.superKey = newValue
        }
        SettingsOption {
            // search: cheat sheet mac symbols modifiers макос
            icon: "keyboard_command_key"
            label: Translation.tr("Symbols for Ctrl, Alt and Shift")
            note: Translation.tr("Like on Mac keyboards")
            value: Config.options.cheatsheet.useMacSymbol
            onEdited: newValue => Config.options.cheatsheet.useMacSymbol = newValue
        }
        SettingsOption {
            // search: cheat sheet function keys f1 f12
            icon: "function"
            label: Translation.tr("Symbols for F1–F12")
            value: Config.options.cheatsheet.useFnSymbol
            onEdited: newValue => Config.options.cheatsheet.useFnSymbol = newValue
        }
        SettingsOption {
            // search: cheat sheet mouse symbols scroll
            icon: "mouse"
            label: Translation.tr("Symbols for mouse buttons and the wheel")
            value: Config.options.cheatsheet.useMouseSymbol
            onEdited: newValue => Config.options.cheatsheet.useMouseSymbol = newValue
        }
        SettingsOption {
            // search: cheat sheet split buttons
            icon: "splitscreen_left"
            label: Translation.tr("Separate keycaps")
            note: Translation.tr("“Ctrl + A” as two keys instead of one")
            value: Config.options.cheatsheet.splitButtons
            onEdited: newValue => Config.options.cheatsheet.splitButtons = newValue
        }
        SettingsNumber {
            // search: cheat sheet keybind font size шрифт
            icon: "format_size"
            label: Translation.tr("Key text size")
            from: 8
            to: 30
            value: Config.options.cheatsheet.fontSize.key
            onEdited: newValue => Config.options.cheatsheet.fontSize.key = newValue
        }
        SettingsNumber {
            // search: cheat sheet description font size шрифт
            icon: "text_fields"
            label: Translation.tr("Description text size")
            from: 8
            to: 30
            value: Config.options.cheatsheet.fontSize.comment
            onEdited: newValue => Config.options.cheatsheet.fontSize.comment = newValue
        }
    }

    DialogButton {
        Layout.alignment: Qt.AlignRight
        buttonText: Translation.tr("Restore defaults")
        enabled: page.keys.some(key => HyprSettings.values[key] !== undefined)
        opacity: enabled ? 1 : 0.4
        onClicked: HyprSettings.reset(page.keys)
    }
}
