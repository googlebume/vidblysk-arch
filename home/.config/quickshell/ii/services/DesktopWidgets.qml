pragma Singleton
pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.kit
import QtQuick
import Quickshell
import Quickshell.Io
import "../modules/common/functions/desktopGrid.js" as Grid

/**
 * The widgets of the desktop: their kinds, the saved list and their places on the grid (modules/common/functions/desktopGrid.js).
 * Everything that changes the list goes through the functions here. Each returns false, or "", when there is nothing to do or no room.
 * The saved place changes only by the user: on another screen or with larger text `placesOn` shows a widget elsewhere, and later back.
 * How to add a kind: docs/WIDGETS.md.
 */
Singleton {
    id: root

    // `file` is in modules/ii/background/widgets/desktop and is compiled only when there is such a widget. The form of the options is made
    // from `options`: { key, name, kind: "choice" | "many" (a list of values) | "switch" | "text" | "number" | "file", usual,
    // choices: [{ value, name, icon, sample, when(values, size) }], from, to, note, when(values): only then it means something, ordered: `many` keeps the order of the user }. `variants`: the choice whose values are separate samples in the gallery
    // `free`(values): then its width and height change apart, see `span`. `starts`(values, size): the span of a new one
    // `icon` of a choice stands next to its name; `sample: false`: not in the gallery, only in the options
    readonly property var shapes: ({ // Of WidgetLevels.qml and WidgetIndicator.qml
        slider: { name: Translation.tr("Thin sliders"), icon: "linear_scale" }, thick: { name: Translation.tr("Thick sliders"), icon: "toggle_on" },
        vertical: { name: Translation.tr("Vertical sliders"), icon: "tune" }, columns: { name: Translation.tr("Thick vertical sliders"), icon: "equalizer" },
        bar: { name: Translation.tr("Bars"), icon: "horizontal_rule" },
        cells: { name: Translation.tr("Cells"), icon: "view_week" }, column: { name: Translation.tr("Columns"), icon: "bar_chart" },
        ring: { name: Translation.tr("Progress rings"), icon: "donut_large" }, arc: { name: Translation.tr("Arcs"), icon: "data_usage" }
    })
    function shapeOption(usual: string, keys: var, samples: var): var {
        return { key: "shape", name: Translation.tr("Shape"), kind: "choice", usual, choices: keys.map(value => ({ value, name: shapes[value].name, icon: shapes[value].icon, sample: samples.includes(value) })) };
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
                    { value: "cookie", name: Translation.tr("Wavy, with hands") }, { value: "plain", name: Translation.tr("Digits without a background") }] },
                { key: "date", name: Translation.tr("Show the date"), kind: "switch", usual: true, when: values => ["digits", "stacked", "marks"].includes(values.face) },
                { key: "seconds", name: Translation.tr("Second hand"), kind: "switch", usual: false, note: Translation.tr("Uses more battery power"), when: values => ["dial", "marks", "calendar"].includes(values.face) }
            ]
        },
        actions: {
            name: Translation.tr("Quick actions"), note: Translation.tr("Buttons of the right sidebar"), icon: "toggle_on", sizes: ["small", "medium", "large"], file: "ActionsContent.qml", variants: "shape",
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
            name: Translation.tr("Music"), note: Translation.tr("What is playing, pause and next"), icon: "music_note", sizes: ["small", "medium"], file: "MusicContent.qml",
            options: [{ key: "colors", name: Translation.tr("Colors of the cover"), kind: "switch", usual: true, when: () => saved.style !== "none" }]
        },
        pomodoro: {
            name: Translation.tr("Pomodoro"), note: Translation.tr("Minutes until the break"), icon: "search_activity", sizes: ["small", "medium"], file: "PomodoroContent.qml",
            options: [{ key: "round", name: Translation.tr("Number of the round"), kind: "switch", usual: true },
                shapeOption("ring", ["ring", "arc"], []), glassOption()]
        },
        todo: {
            name: Translation.tr("Tasks"), note: Translation.tr("Unfinished tasks, a click on the checkbox finishes one"), icon: "checklist", sizes: ["small", "medium", "large"], file: "TodoContent.qml",
            options: [
                { key: "showDone", name: Translation.tr("Show finished tasks"), kind: "switch", usual: false },
                { key: "order", name: Translation.tr("At the top"), kind: "choice", usual: "newest", choices: [
                    { value: "newest", name: Translation.tr("New tasks") }, { value: "oldest", name: Translation.tr("Old tasks") }] }
            ]
        },
        note: {
            name: Translation.tr("Note"), note: Translation.tr("The beginning of your notes from the overlay"), icon: "note_stack", sizes: ["small", "medium", "large"], file: "NoteContent.qml",
            options: [
                { key: "textSize", name: Translation.tr("Text size"), kind: "choice", usual: "medium", choices: [
                    { value: "small", name: Translation.tr("Smaller") }, { value: "medium", name: Translation.tr("Usual") }, { value: "large", name: Translation.tr("Larger") }] }
            ]
        },
        photo: {
            name: Translation.tr("Photo"), note: Translation.tr("One picture or a folder of them in turn"), icon: "imagesmode", sizes: ["small", "medium", "large"], file: "PhotoContent.qml",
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
        { key: "style", name: Translation.tr("Look"), kind: "choice", usual: "", when: values => saved.style !== "none" && !["cookie", "plain"].includes(values.face), choices: [
            { value: "", name: Translation.tr("Like the others") }, { value: "material", name: Translation.tr("Frosted look") }, { value: "clear", name: Translation.tr("Transparent look") }] }
    ]
    /** How the background of a widget looks: { style, transparency, blur }. The last two, in %, are the same for all widgets and are not those of the panels */
    function lookOf(entry: var): var {
        // Without backgrounds is for all at once. With more contrast they come back, solid
        const none = saved.style === "none", style = none ? (Theme.increaseContrast ? "material" : "none") : valuesOf(entry).style || saved.style, usual = style === "clear" ? { transparency: 38, blur: 7 } : { transparency: 25, blur: 88 };
        const level = key => saved[key] >= 0 ? Math.min(100, saved[key]) : usual[key];
        return { style, transparency: level("transparency"), blur: level("blur") };
    }
    readonly property real sharedBlur: 25 // From this % on one small copy of the wallpaper is enough for all
    readonly property var sizeNames: ({ small: Translation.tr("Small widget"), medium: Translation.tr("Medium widget"), large: Translation.tr("Large widget") })
    /** What the form of a kind consists of */
    function optionsOf(type: string): var {
        return [...(types[type]?.options ?? []), ...commonOptions];
    }
    /** Those of them that mean something with the present values */
    function optionsFor(entry: var): var {
        const values = valuesOf(entry);
        return optionsOf(entry?.type ?? "").filter(option => !option.when || option.when(values))
            .map(option => option.choices?.some(c => c.when) ? Object.assign({}, option, { choices: option.choices.filter(c => !c.when || c.when(values, entry.size)) }) : option);
    }
    /** Names of the values of a choice, for the user */
    function namesOf(type: string, key: string, values: var): string {
        const choices = types[type]?.options.find(option => option.key === key)?.choices ?? [];
        return Array.from(values).map(v => choices.find(c => c.value === v)?.name ?? "").join(", ");
    }
    /** The name of its shape, for a kind that has several */
    function variantOf(entry: var): string {
        const kind = types[entry?.type], choice = kind?.options.find(option => option.key === kind.variants);
        return choice?.choices.find(c => c.value === valuesOf(entry)[choice.key])?.name ?? "";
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

    readonly property var saved: Config.options.background.desktop
    property string editedScreen: "" // Set by DesktopEdit.qml: there a widget can only be dragged, its content takes no clicks

    // What can be shown, by id. Entries that are damaged or of a newer version stay in the file
    function isKnown(entry: var): bool {
        return typeof entry?.id === "string" && entry.id !== "" && (types[entry.type]?.sizes.includes(entry.size) ?? false);
    }
    readonly property var known: {
        const found = {};
        for (const entry of saved.items) if (isKnown(entry) && !found[entry.id]) found[entry.id] = entry;
        return found;
    }
    function on(screenName: string): var {
        return Object.values(known).filter(entry => entry.screen === screenName);
    }

    // ---- Grid

    function gridOf(screen: var): var {
        const bar = Config.options.bar, dock = Config.options.dock, sizes = Appearance.sizes;
        const insets = { left: 0, top: 0, right: 0, bottom: 0 };
        // From the options and not from Hyprland: it answers late, and the widgets would jump at each start and each time the bar hides
        if (bar.screenList.length === 0 || bar.screenList.includes(screen.name)) {
            if (bar.vertical) insets[bar.bottom ? "right" : "left"] = sizes.verticalBarWidth;
            else insets[bar.bottom ? "bottom" : "top"] = sizes.barHeight;
        }
        if (dock.enable && dock.pinnedOnStartup) insets.bottom += dock.height + 6 + sizes.hyprlandGapsOut; // As in Dock.qml
        return Grid.make(screen.width, screen.height, insets, Theme.textScale);
    }
    // A widget of a free size has `span` { columns, rows } beside `size`, which stays the name that goes into it. In the functions here a
    // size is a name or such a span; what is shown is in the place, as it can be smaller than what is saved
    function isFree(entry: var): bool { return types[entry?.type]?.free?.(valuesOf(entry)) ?? false; }
    function extentOf(entry: var): var {
        const span = entry.span;
        return isFree(entry) && Number.isFinite(span?.columns) && Number.isFinite(span?.rows) ? { columns: span.columns, rows: span.rows } : entry.size;
    }
    function shownExtent(entry: var, place: var): var { return place?.columns ? { columns: place.columns, rows: place.rows } : entry.size; }
    /** Its size among sizeNames, or "": one of its own */
    function sizeOf(entry: var): string {
        if (!entry) return "";
        const at = extentOf(entry);
        return typeof at === "string" ? at : Object.keys(Grid.SIZES).find(name => Grid.SIZES[name].columns === at.columns && Grid.SIZES[name].rows === at.rows) ?? "";
    }
    function boxOf(screen: var, size: var, place: var): rect {
        const box = Grid.box(gridOf(screen), size, place);
        return Qt.rect(box.x, box.y, box.width, box.height);
    }
    /** { id: { column, row } }, a widget without any room is missing. One of a free size has columns and rows too */
    function placesOn(screen: var): var {
        return Grid.layout(gridOf(screen), on(screen.name).map(entry => ({ id: entry.id, size: extentOf(entry), column: entry.column, row: entry.row })));
    }
    function takenOn(screen: var, exceptId: string): var {
        const places = placesOn(screen);
        return Object.keys(places).filter(id => id !== exceptId).map(id => Grid.block(shownExtent(known[id], places[id]), places[id]));
    }
    /** Where a widget lands when its corner is let go at this point of the screen. null: no room */
    function landing(screen: var, size: var, x: real, y: real, id: string): var {
        const grid = gridOf(screen);
        return Grid.nearest(grid, size, Grid.placeAt(grid, x, y), takenOn(screen, id));
    }
    /** Of these sizes the one nearest to a box in px. `now` holds on a little longer, so it does not flicker half way */
    function sizeNear(screen: var, sizes: var, width: real, height: real, now: string): string {
        let best = "", least = Infinity;
        for (const size of sizes) {
            const box = boxOf(screen, size, { column: 0, row: 0 }), far = Math.hypot(box.width - width, box.height - height) - (size === now ? 16 : 0);
            if (far < least) { best = size; least = far; }
        }
        return best;
    }
    /** The same for a free size: { columns, rows, crowded } with room where the widget is */
    function spanNear(id: string, width: real, height: real, now: var): var {
        const screen = screenOf(known[id]), place = screen ? placesOn(screen)[id] : null;
        return place ? Grid.spanNear(gridOf(screen), place, width, height, takenOn(screen, id), now) : null;
    }
    /** What a new widget takes: the size, or a span of its own shape */
    function extentFor(type: string, size: string, options: var): var {
        const entry = { type, options }, span = types[type]?.starts?.(valuesOf(entry), size);
        return span && isFree(entry) ? span : size;
    }
    function nameOf(size: var): string { return typeof size === "string" ? size : Grid.nameWithin(size); }
    /** Is there room for another size? The corner stays, and the neighbours do not make way */
    function fits(id: string, size: string): bool {
        const entry = known[id], screen = screenOf(entry);
        return screen !== null && types[entry.type].sizes.includes(size) && Grid.isFree(gridOf(screen), size, placesOn(screen)[id], takenOn(screen, id));
    }
    function screenOf(entry: var): var { return Quickshell.screens.find(s => s.name === entry?.screen) ?? null; }
    /** For a new widget. null: no room */
    function freePlace(screen: var, size: var): var {
        return Grid.nearest(gridOf(screen), size, null, takenOn(screen, ""));
    }

    // ---- Changes

    function write(items: var): bool { // Always a new list: a change inside of the old one would not be saved
        if (JSON.stringify(items) === JSON.stringify(saved.items)) return false;
        saved.items = items;
        return true;
    }
    function change(id: string, values: var): bool { // values null: away with it
        const items = Array.from(saved.items), at = items.findIndex(entry => isKnown(entry) && entry.id === id);
        if (at < 0) return false;
        const old = JSON.parse(JSON.stringify(items[at])); // The entry itself is a view of its place in the list and shows the next one later
        items.splice(at, 1, ...(values ? [Object.assign({}, old, values)] : []));
        if (!write(items)) return false;
        record(() => put(id, old, at));
        return true;
    }
    /** `place` as from landing(), or null for the first free one. Returns the id */
    function add(type: string, size: string, screen: var, place: var, values: var): string {
        if (!types[type]?.sizes.includes(size)) return "";
        const extent = extentFor(type, size, values), at = place ?? freePlace(screen, extent);
        if (!at) return "";
        const used = Array.from(saved.items, entry => entry?.id);
        let id = "";
        for (let i = 1; id === "" || used.includes(id); i++) id = `${type}-${i}`;
        write([...saved.items, Object.assign({ id, type, size, screen: screen.name, column: at.column, row: at.row, options: values ?? {} }, spanIn(extent))]);
        record(() => put(id, null, 0));
        return id;
    }
    function remove(id: string): bool {
        return change(id, null);
    }
    /** To the nearest free place. The same place again also counts: it may be shown there only for want of room at the saved one */
    function move(id: string, screen: var, column: real, row: real): bool {
        const entry = known[id];
        if (!entry) return false;
        const from = screenOf(entry), size = shownExtent(entry, from ? placesOn(from)[id] : null);
        const at = Grid.nearest(gridOf(screen), size, { column, row }, takenOn(screen, id));
        return at !== null && change(id, Object.assign({ screen: screen.name, column: at.column, row: at.row }, spanIn(size)));
    }
    function resize(id: string, size: string): bool {
        if (!fits(id, size)) return false;
        const place = placesOn(screenOf(known[id]))[id];
        return change(id, Object.assign({ size, column: place.column, row: place.row }, isFree(known[id]) ? { span: Object.assign({}, Grid.SIZES[size]) } : {}));
    }
    function spanIn(size: var): var { return typeof size === "string" ? {} : { size: Grid.nameWithin(size), span: { columns: size.columns, rows: size.rows } }; }
    /** A free size, cut to its limits. The corner stays */
    function stretch(id: string, columns: real, rows: real): bool {
        const entry = known[id], screen = screenOf(entry), place = screen && isFree(entry) ? placesOn(screen)[id] : null;
        const span = place ? Grid.limited(gridOf(screen), { columns, rows }) : null;
        return span !== null && Grid.isFree(gridOf(screen), span, place, takenOn(screen, id)) && change(id, Object.assign({ column: place.column, row: place.row }, spanIn(span)));
    }
    /** One step to a side, over the neighbours that are in the way. For the arrow keys */
    function step(id: string, dx: int, dy: int): bool {
        const entry = known[id], screen = screenOf(entry), from = screen ? placesOn(screen)[id] : null;
        if (!from) return false;
        const size = shownExtent(entry, from), to = Grid.next(gridOf(screen), size, from, dx, dy, takenOn(screen, id));
        return to !== null && change(id, Object.assign(to, spanIn(size)));
    }
    /** Only the options in `values`, the others stay */
    function setOptions(id: string, values: var): bool {
        const entry = known[id];
        if (!entry || !Object.keys(values).every(key => optionsOf(entry.type).some(option => option.key === key && isValid(option, values[key])))) return false;
        const old = typeof entry.options === "object" && !Array.isArray(entry.options) ? entry.options : {};
        const next = { options: Object.assign({}, old, values) }, moved = settled(entry, Object.assign({}, entry, next));
        if (!moved) return false;
        const kinds = optionsOf(entry.type).filter(option => option.key in values).map(option => option.kind);
        tag = kinds.every(kind => kind === "text" || kind === "number") ? `${id} ${Object.keys(values)}` : ""; // A word is one step, not each of its letters
        const did = change(id, Object.assign(next, moved));
        tag = "";
        return did;
    }

    /** Size and place for a widget that gets a free size by its options, or loses it. null: no room */
    function settled(entry: var, next: var): var {
        const screen = screenOf(entry), place = screen ? placesOn(screen)[entry.id] : null;
        if (!place || isFree(entry) === isFree(next)) return {};
        const grid = gridOf(screen), taken = takenOn(screen, entry.id);
        if (isFree(next)) { // The one it had before, if it goes there again
            const span = Grid.limited(grid, next.span);
            return span && Grid.isFree(grid, span, place, taken) ? Object.assign({ column: place.column, row: place.row }, spanIn(span)) : { span: Object.assign({}, Grid.SIZES[entry.size]) };
        }
        const size = Grid.nameWithin(shownExtent(entry, place)), at = Grid.nearest(grid, size, place, taken); // A narrow one may have to move
        return at ? { size, column: at.column, row: at.row } : null;
    }

    // ---- Undo. A step puts back only its own entry: what another window or a widget has written since then stays

    property var steps: [] // { tag, undo }
    property string tag: ""
    property bool undoing: false
    function record(undo: var): void {
        if (undoing || tag !== "" && steps[steps.length - 1]?.tag === tag) return;
        steps = [...steps.slice(-49), { tag, undo }];
    }
    function endStep(): void { // The next change of the same text is a step of its own
        if (steps.length && steps[steps.length - 1].tag !== "") steps = [...steps.slice(0, -1), { tag: "", undo: steps[steps.length - 1].undo }];
    }
    function undo(): bool {
        while (steps.length) {
            const last = steps[steps.length - 1];
            steps = steps.slice(0, -1);
            undoing = true;
            const did = last.undo();
            undoing = false;
            if (did) return true;
        }
        return false;
    }
    function put(id: string, entry: var, index: int): bool { // null: away with it
        const items = Array.from(saved.items), at = items.findIndex(e => e?.id === id);
        if (at >= 0) items.splice(at, 1, ...(entry ? [entry] : []));
        else if (entry) items.splice(Math.min(index, items.length), 0, entry);
        return write(items);
    }

    readonly property bool shipped: Config.ready && Quickshell.screens.length > 0 && Array.from(saved.items).some(entry => entry?.screen === "")
    onShippedChanged: if (shipped) Qt.callLater(adoptShipped)
    /** Widgets that come with the installation name no screen, as it is not known there: they go to the first one.
     *  `right` keeps the distance to the right edge, as another screen has another number of columns */
    function adoptShipped(): void {
        const screen = Quickshell.screens[0], items = Array.from(saved.items);
        if (!screen || !items.some(entry => entry?.screen === "")) return;
        const columns = gridOf(screen).columns;
        write(items.map(entry => {
            if (entry?.screen !== "") return entry;
            const next = Object.assign(JSON.parse(JSON.stringify(entry)), { screen: screen.name });
            if (Number.isFinite(next.right)) next.column = Math.max(0, columns - next.right);
            delete next.right;
            return next;
        }));
    }

    /** The weather used to be a widget of its own with a free place. Its switch is on only until this has run */
    function adoptOldWeather(): void {
        const old = Config.options.background.widgets.weather, screen = Quickshell.screens[0];
        if (!old.enable || !screen) return;
        const grid = gridOf(screen);
        const place = Grid.nearest(grid, "small", Grid.placeAt(grid, old.x, old.y), takenOn(screen, ""));
        if (add("weather", "small", screen, place, null) !== "") old.enable = false; // Without room it waits for the next start
    }

    /** So did the clock. Now that one is only on the lock screen. `area`: where it is on the desktop */
    function adoptOldClock(area: rect): void {
        const old = Config.options.background.widgets.clock, cookie = old.style === "cookie";
        if (!old.enable || old.showOnlyWhenLocked || area.width < 1) return;
        let did = false;
        for (const screen of Quickshell.screens) {
            const grid = gridOf(screen);
            for (const size of cookie ? ["large", "small"] : ["medium", "small"]) {
                const box = Grid.box(grid, size, { column: 0, row: 0 });
                const at = Grid.nearest(grid, size, Grid.placeAt(grid, area.x + (area.width - box.width) / 2, area.y + (area.height - box.height) / 2), takenOn(screen, ""));
                if (!at || add("clock", size, screen, at, { face: cookie ? "cookie" : "plain" }) === "") continue;
                did = true;
                break;
            }
        }
        if (!did) return; // Without room it waits for the next start
        old.showOnlyWhenLocked = true;
        steps = [];
    }

    IpcHandler {
        target: "desktopWidgets"
        function add(type: string, size: string): string { return root.add(type, size, Quickshell.screens[0], null, null) || "no room or no such widget"; }
        function remove(id: string): bool { return root.remove(id); }
        function move(id: string, column: int, row: int): bool { return root.move(id, Quickshell.screens[0], column, row); }
        function resize(id: string, size: string): bool { return root.resize(id, size); }
        function stretch(id: string, columns: real, rows: real): bool { return root.stretch(id, columns, rows); }
        function set(id: string, key: string, value: string): bool { // As JSON: true, 5, "text"
            try { return root.setOptions(id, { [key]: JSON.parse(value) }); } catch (e) { return false; }
        }
        function list(): string { return JSON.stringify(Quickshell.screens.map(s => ({ screen: s.name, places: root.placesOn(s) }))); }
    }
}
