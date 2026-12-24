pragma Singleton
pragma ComponentBehavior: Bound
import qs.services
import QtQuick
import Quickshell

/** The kinds of widgets and their options, the same for each WidgetBoard. How to add a kind: docs/WIDGETS.md. */
Singleton {
    id: root

    // `file` is in modules/ii/background/widgets/desktop and is compiled only when there is such a widget. The form of the options is made
    // from `options`: { key, name, kind: "choice" | "many" (a list of values) | "switch" | "text" | "number" | "file", usual,
    // choices: [{ value, name, icon, sample, when(values, size) }], from, to, note, when(values, size, board): only then it means something, ordered: `many` keeps the order of the user }. `variants`: the choice whose values are separate samples in the gallery
    // `free`(values): then its width and height change apart, see `span`. `starts`(values, size): the span of a new one
    // `icon` of a choice stands next to its name; `sample: false`: not in the gallery, only in the options
    // `personal`: on the lock screen anyone can see it, the gallery says so
    // For a board that is only looked at (`readOnly`): `controls` of a kind: there is nothing in it but buttons, so it is not there. `instead` of a choice: what it becomes
    readonly property var shapes: ({ // Of WidgetLevels.qml and WidgetIndicator.qml
        slider: { name: Translation.tr("Thin sliders"), icon: "linear_scale", instead: "bar" }, thick: { name: Translation.tr("Thick sliders"), icon: "toggle_on", instead: "bar" },
        vertical: { name: Translation.tr("Vertical sliders"), icon: "tune", instead: "column" }, columns: { name: Translation.tr("Thick vertical sliders"), icon: "equalizer", instead: "column" },
        bar: { name: Translation.tr("Bars"), icon: "horizontal_rule" },
        cells: { name: Translation.tr("Cells"), icon: "view_week" }, column: { name: Translation.tr("Columns"), icon: "bar_chart" },
        ring: { name: Translation.tr("Progress rings"), icon: "donut_large" }, arc: { name: Translation.tr("Arcs"), icon: "data_usage" }
    })
    function shapeOption(usual: string, keys: var, samples: var): var {
        return { key: "shape", name: Translation.tr("Shape"), kind: "choice", usual, choices: keys.map(value => ({ value, name: shapes[value].name, icon: shapes[value].icon, instead: shapes[value].instead, sample: samples.includes(value) })) };
    }
    function isStanding(values: var): bool { return ["vertical", "columns", "column"].includes(values.shape); }
    function isLong(values: var, size: string): bool { return isStanding(values) || size !== "small"; } // A slider with room for more
    function glassOption(): var {
        return { key: "glass", name: Translation.tr("Liquid glass"), kind: "switch", usual: true };
    }
    function colorOption(usual: string): var {
        return { key: "color", name: Translation.tr("Color"), kind: "choice", usual, choices: [
            { value: "accent", name: Translation.tr("Accent color") }, { value: "own", name: Translation.tr("Each has its own") }, { value: "ramp", name: Translation.tr("From green to red") }, { value: "mono", name: Translation.tr("Black and white") }] };
    }
    readonly property var types: ({
        clock: {
            name: Translation.tr("Clock"), note: Translation.tr("The time with hands, in digits or with a calendar"), icon: "schedule", sizes: ["small", "medium", "large"], file: "ClockContent.qml", variants: "face",
            free: values => ["digits", "stacked", "plain"].includes(values.face),
            options: [
                { key: "face", name: Translation.tr("Shape"), kind: "choice", usual: "dial", choices: [
                    { value: "dial", name: Translation.tr("Dial") }, { value: "marks", name: Translation.tr("Marks along the edge") },
                    { value: "digits", name: Translation.tr("Digits") }, { value: "stacked", name: Translation.tr("Hours above minutes") },
                    { value: "calendar", name: Translation.tr("With a calendar") }, { value: "rings", name: Translation.tr("Rings") },
                    { value: "cookie", name: Translation.tr("Wavy, with hands"), instead: "dial" }, { value: "plain", name: Translation.tr("Digits without a background"), instead: "digits" }] },
                { key: "date", name: Translation.tr("Show the date"), kind: "switch", usual: true, when: values => ["digits", "stacked", "marks"].includes(values.face) },
                { key: "seconds", name: Translation.tr("Second hand"), kind: "switch", usual: false, note: Translation.tr("Uses more battery power"), when: values => ["dial", "marks", "calendar"].includes(values.face) }
            ]
        },
        actions: {
            name: Translation.tr("Quick actions"), note: Translation.tr("Buttons of the right sidebar"), icon: "toggle_on", controls: true, sizes: ["small", "medium", "large"], file: "ActionsContent.qml", variants: "shape",
            free: () => true,
            options: [
                { key: "items", name: Translation.tr("Buttons"), kind: "many", ordered: true, usual: ["network", "bluetooth", "notifications", "nightLight"], note: Translation.tr("In the order you select them"), choices: [
                    { value: "network", name: Translation.tr("Internet"), icon: "wifi" },
                    { value: "bluetooth", name: Translation.tr("Bluetooth"), icon: "bluetooth" },
                    { value: "audio", name: Translation.tr("Sound output"), icon: "volume_up" },
                    { value: "mic", name: Translation.tr("Sound input"), icon: "mic" },
                    { value: "notifications", name: Translation.tr("Notifications"), icon: "notifications" },
                    { value: "nightLight", name: Translation.tr("Night light"), icon: "bedtime" },
                    { value: "darkMode", name: Translation.tr("Dark theme"), icon: "contrast" },
                    { value: "idleInhibitor", name: Translation.tr("Keep awake"), icon: "coffee" },
                    { value: "powerProfile", name: Translation.tr("Power"), icon: "bolt" },
                    { value: "gameMode", name: Translation.tr("Game mode"), icon: "gamepad" },
                    { value: "easyEffects", name: Translation.tr("EasyEffects"), icon: "graphic_eq" },
                    { value: "onScreenKeyboard", name: Translation.tr("On-screen keyboard"), icon: "keyboard" },
                    { value: "musicRecognition", name: Translation.tr("Recognize music"), icon: "music_cast" },
                    { value: "cloudflareWarp", name: Translation.tr("Cloudflare WARP"), icon: "cloud_lock" },
                    { value: "screenSnip", name: Translation.tr("Screenshot"), icon: "screenshot_region" },
                    { value: "colorPicker", name: Translation.tr("Color picker"), icon: "colorize" },
                    { value: "search", name: Translation.tr("Search"), icon: "search" },
                    { value: "wallpaper", name: Translation.tr("Wallpaper"), icon: "wallpaper" },
                    { value: "settings", name: Translation.tr("Settings"), icon: "settings" },
                    { value: "lock", name: Translation.tr("Lock"), icon: "lock" },
                    { value: "session", name: Translation.tr("Shut down or sign out"), icon: "power_settings_new" }] },
                { key: "shape", name: Translation.tr("Shape"), kind: "choice", usual: "circles", choices: [
                    { value: "circles", name: Translation.tr("Round buttons") }, { value: "squares", name: Translation.tr("Square buttons"), sample: false }, { value: "tiles", name: Translation.tr("Tiles with a status") }, { value: "switches", name: Translation.tr("Switches") }] },
                { key: "glass", name: Translation.tr("Liquid glass"), kind: "switch", usual: true, when: values => values.shape === "switches" },
                { key: "names", name: Translation.tr("Show names"), kind: "switch", usual: false, when: values => !["tiles", "switches"].includes(values.shape) },
                { key: "color", name: Translation.tr("Color"), kind: "choice", usual: "accent", choices: [
                    { value: "accent", name: Translation.tr("Accent color") }, { value: "own", name: Translation.tr("Each has its own") }, { value: "mono", name: Translation.tr("Black and white") }] }
            ]
        },
        levels: {
            name: Translation.tr("Levels"), note: Translation.tr("Volume, brightness, battery and load"), icon: "tune", sizes: ["small", "medium", "large"], file: "LevelsContent.qml", variants: "shape",
            free: isStanding, starts: (values, size) => isStanding(values) ? { small: { columns: 2, rows: 4 }, medium: { columns: 3, rows: 4 } }[size] : undefined,
            options: [
                { key: "items", name: Translation.tr("What to show"), kind: "many", ordered: true, usual: ["volume", "brightness", "battery"], note: Translation.tr("In the order you select them"), choices: [
                    { value: "volume", name: Translation.tr("Volume"), icon: "volume_up" },
                    { value: "brightness", name: Translation.tr("Brightness"), icon: "light_mode" },
                    { value: "mic", name: Translation.tr("Microphone"), icon: "mic" },
                    { value: "battery", name: Translation.tr("Battery"), icon: "battery_android_full" },
                    { value: "cpu", name: Translation.tr("Processor"), icon: "memory" },
                    { value: "memory", name: Translation.tr("Memory"), icon: "memory_alt" },
                    { value: "swap", name: Translation.tr("Swap"), icon: "swap_horiz" }] },
                shapeOption("slider", ["slider", "thick", "vertical", "columns", "bar", "column", "cells", "ring", "arc"], ["slider", "vertical", "column", "cells", "ring"]),
                glassOption(),
                colorOption("accent"),
                { key: "percents", name: Translation.tr("Show percentages"), kind: "switch", usual: true },
                { key: "slider", name: Translation.tr("On the slider"), kind: "many", usual: [], when: values => ["slider", "thick", "vertical", "columns"].includes(values.shape), choices: [
                    { value: "ticks", name: Translation.tr("Marks"), icon: "straighten", when: isLong },
                    { value: "labels", name: Translation.tr("Marks with percentages, if there is room"), icon: "percent", when: (values, size) => !isStanding(values) && size !== "small" },
                    { value: "steps", name: Translation.tr("Moves in steps of 10 %"), icon: "stairs" },
                    { value: "ends", name: Translation.tr("Buttons − and +, if there is room"), icon: "exposure", when: isLong },
                    { value: "middle", name: Translation.tr("Fill from the middle"), icon: "align_horizontal_center", when: values => !(values.glass && values.slider.includes("bare")) },
                    { value: "bare", name: Translation.tr("Without the knob"), icon: "visibility_off" }] }
            ]
        },
        calendar: {
            name: Translation.tr("Calendar"), note: Translation.tr("Today, the week or the month"), icon: "calendar_month", sizes: ["small", "medium", "large"], file: "CalendarContent.qml",
            free: () => true,
            options: [
                { key: "view", name: Translation.tr("Shape"), kind: "choice", usual: "", choices: [
                    { value: "", name: Translation.tr("By size"), icon: "aspect_ratio" }, { value: "day", name: Translation.tr("Day"), icon: "calendar_today" },
                    { value: "week", name: Translation.tr("Week"), icon: "calendar_view_week" }, { value: "month", name: Translation.tr("Month"), icon: "calendar_month" }] },
                glassOption(),
                { key: "color", name: Translation.tr("Color"), kind: "choice", usual: "accent", choices: [
                    { value: "accent", name: Translation.tr("Accent color") }, { value: "red", name: Translation.tr("Red") }, { value: "mono", name: Translation.tr("Black and white") }] },
                { key: "weekend", name: Translation.tr("Paler weekends"), kind: "switch", usual: true },
                { key: "firstDay", name: Translation.tr("First day of the week"), kind: "choice", usual: "", choices: [
                    { value: "", name: Translation.tr("By language") }, { value: "monday", name: Translation.tr("Monday") }, { value: "sunday", name: Translation.tr("Sunday") }] }
            ]
        },
        weather: {
            name: Translation.tr("Weather"), note: Translation.tr("Temperature now and in the next hours"), icon: "partly_cloudy_day", sizes: ["small", "medium", "large"], file: "WeatherContent.qml",
            options: [
                { key: "city", name: Translation.tr("City"), kind: "text", usual: "", note: Translation.tr("If empty, the same as in the menu bar") },
                { key: "feelsLike", name: Translation.tr("Show what it feels like"), kind: "switch", usual: false }
            ]
        },
        system: {
            name: Translation.tr("System"), note: Translation.tr("Load of the processor and memory"), icon: "monitoring", sizes: ["small", "medium", "large"], file: "SystemContent.qml", free: isStanding,
            options: [
                { key: "cpu", name: Translation.tr("Processor"), kind: "switch", usual: true },
                { key: "memory", name: Translation.tr("Memory"), kind: "switch", usual: true },
                { key: "swap", name: Translation.tr("Swap"), kind: "switch", usual: true },
                { key: "graph", name: Translation.tr("On the graph"), kind: "many", usual: ["cpu", "memory"], note: Translation.tr("In the medium and large size"), choices: [
                    { value: "cpu", name: Translation.tr("Processor") },
                    { value: "memory", name: Translation.tr("Memory") }, { value: "swap", name: Translation.tr("Swap") }] },
                { key: "chart", name: Translation.tr("Graph"), kind: "choice", usual: "line", when: values => values.graph.length > 0, note: Translation.tr("In the medium and large size"), choices: [
                    { value: "line", name: Translation.tr("Lines on a graph"), icon: "show_chart" }, { value: "area", name: Translation.tr("Areas"), icon: "area_chart" }, { value: "bars", name: Translation.tr("Columns"), icon: "bar_chart" }] },
                shapeOption("bar", ["bar", "cells", "column", "ring", "arc"], []),
                glassOption(),
                colorOption("own")
            ]
        },
        battery: {
            name: Translation.tr("Battery"), note: Translation.tr("Charge of the laptop and of Bluetooth devices"), icon: "battery_android_full", sizes: ["small", "medium"], file: "BatteryContent.qml", available: Battery.available,
            options: [{ key: "bluetooth", name: Translation.tr("Bluetooth devices"), kind: "switch", usual: true, note: Translation.tr("In the medium size") },
                shapeOption("ring", ["ring", "arc", "bar", "cells"], []), glassOption()]
        },
        music: {
            name: Translation.tr("Music"), note: Translation.tr("What is playing, pause and next"), icon: "music_note", sizes: ["small", "medium"], file: "MusicContent.qml", personal: true,
            options: [{ key: "colors", name: Translation.tr("Colors of the cover"), kind: "switch", usual: true, when: (values, size, board) => board.saved.style !== "none" }]
        },
        pomodoro: {
            name: Translation.tr("Pomodoro"), note: Translation.tr("Minutes until the break"), icon: "search_activity", sizes: ["small", "medium"], file: "PomodoroContent.qml",
            options: [{ key: "round", name: Translation.tr("Number of the round"), kind: "switch", usual: true },
                shapeOption("ring", ["ring", "arc"], []), glassOption()]
        },
        todo: {
            name: Translation.tr("Tasks"), note: Translation.tr("Unfinished tasks, a click on the checkbox finishes one"), icon: "checklist", sizes: ["small", "medium", "large"], file: "TodoContent.qml", personal: true,
            options: [
                { key: "showDone", name: Translation.tr("Show finished tasks"), kind: "switch", usual: false },
                { key: "order", name: Translation.tr("At the top"), kind: "choice", usual: "newest", choices: [
                    { value: "newest", name: Translation.tr("New tasks") }, { value: "oldest", name: Translation.tr("Old tasks") }] }
            ]
        },
        note: {
            name: Translation.tr("Note"), note: Translation.tr("The beginning of your notes from the overlay"), icon: "note_stack", sizes: ["small", "medium", "large"], file: "NoteContent.qml", personal: true,
            options: [
                { key: "textSize", name: Translation.tr("Text size"), kind: "choice", usual: "medium", choices: [
                    { value: "small", name: Translation.tr("Smaller") }, { value: "medium", name: Translation.tr("Usual") }, { value: "large", name: Translation.tr("Larger") }] }
            ]
        },
        photo: {
            name: Translation.tr("Photo"), note: Translation.tr("One picture or a folder of them in turn"), icon: "imagesmode", sizes: ["small", "medium", "large"], file: "PhotoContent.qml", personal: true,
            options: [
                { key: "path", name: Translation.tr("File or folder"), kind: "file", usual: "" },
                { key: "every", name: Translation.tr("Change the photo"), kind: "choice", usual: 1, note: Translation.tr("For a folder"), choices: [
                    { value: 1, name: Translation.tr("Every hour") }, { value: 6, name: Translation.tr("Every 6 hours") }, { value: 24, name: Translation.tr("Every day") }] },
                { key: "fit", name: Translation.tr("Photo in the frame"), kind: "choice", usual: "fill", choices: [
                    { value: "fill", name: Translation.tr("Fill") }, { value: "fit", name: Translation.tr("Fit") }] },
                { key: "caption", name: Translation.tr("Show the file name"), kind: "switch", usual: false }
            ]
        }
    })
    readonly property var commonOptions: [
        { key: "style", name: Translation.tr("Look"), kind: "choice", usual: "", when: (values, size, board) => board.saved.style !== "none" && !["cookie", "plain"].includes(values.face), choices: [
            { value: "", name: Translation.tr("Like the others") }, { value: "material", name: Translation.tr("Frosted look") }, { value: "clear", name: Translation.tr("Transparent look") }] }
    ]
    readonly property real sharedBlur: 25 // From this % on one small copy of the wallpaper is enough for all
    readonly property var sizeNames: ({ small: Translation.tr("Small widget"), medium: Translation.tr("Medium widget"), large: Translation.tr("Large widget") })
    /** What the form of a kind consists of */
    function optionsOf(type: string): var {
        return [...(types[type]?.options ?? []), ...commonOptions];
    }
    /** Names of the values of a choice, for the user */
    function namesOf(type: string, key: string, values: var): string {
        const choices = types[type]?.options.find(option => option.key === key)?.choices ?? [];
        return Array.from(values).map(v => choices.find(c => c.value === v)?.name ?? "").join(", ");
    }
    function isValid(option: var, value: var): bool {
        if (option.kind === "choice") return option.choices.some(c => c.value === value);
        if (option.kind === "many") return typeof value === "object" && value !== null && Array.from(value).every(v => option.choices.some(c => c.value === v));
        if (option.kind === "switch") return typeof value === "boolean";
        if (option.kind === "number") return typeof value === "number" && value >= option.from && value <= option.to;
        return typeof value === "string"; // text, file
    }
    /** All options of a widget. In place of a missing or a damaged one is the usual value */
    function valuesOf(entry: var): var {
        const values = {};
        for (const option of optionsOf(entry?.type ?? "")) {
            let saved = entry?.options?.[option.key];
            if (option.kind === "many" && typeof saved === "string") saved = [saved]; // It was a choice of one before
            values[option.key] = !isValid(option, saved) ? option.usual : option.kind !== "many" ? saved
                : option.ordered ? Array.from(saved).filter((v, i, all) => all.indexOf(v) === i) : option.choices.map(c => c.value).filter(v => Array.from(saved).includes(v));
        }
        return values;
    }
    function sourceOf(type: string): string {
        // Not shellPath: with another address the WidgetContent inside would be another type than the one WidgetFrame knows
        return types[type] ? Qt.resolvedUrl(`../modules/ii/background/widgets/desktop/${types[type].file}`).toString() : "";
    }
}
