pragma Singleton
import QtQuick

/** Semantic tokens of the kit. Components read only these, never raw colors. */
QtObject {
    id: root

    // Environment, changed from the toolbar of the gallery
    property bool dark: true
    property bool increaseContrast: false
    property bool reduceMotion: false
    property bool reduceTransparency: false
    property real textScale: 1 // Dynamic Type
    property real slow: 1 // 1: normal speed, 5: slow motion for looking at animations
    property string accentName: "blue"
    property bool liquid: true // Controls swell, stretch after the pointer and flow into each other
    readonly property bool liquidGlass: liquid && !reduceMotion && !reduceTransparency && !increaseContrast // The full effect: lens, light, necks
    property bool windowActive: true // Selection and accents fade when the window loses focus
    property Item backdrop: null // What popups show through their glass. The gallery sets it

    // Taste, for a settings page. 1 and the empty values give the look of the kit
    property color customAccent: "transparent" // Any color instead of accentName. transparent: accentName counts
    property var colors: ({}) // Own colors for a theme: label, windowBg, contentBg, groupedBg, raisedBg, controlBg, destructive, success, link. The others follow them
    function own(name: string, usual: color): color { return colors[name] ?? usual; }
    property real radiusScale: 1 // Corners. Capsules stay capsules
    property real springPace: 1 // Multiplies `response` of every spring: 2 is slower and softer
    property real springBounce: 1 // 0: no spring bounces, 2: twice as lively
    property real pressSwell: 1 // SLiquid: how much a pressed control grows,
    property real pressStretch: 1 // how far it goes after the pointer,
    property real pressBounce: 1 // and how long it swings when let go. 0: none
    property real glassBend: 1 // SGlass: refraction,
    property real glassBlur: 1 // blur of what is behind,
    property real glassRim: 1 // and light of the edge
    property real glassFill: 0.94 // Opacity of glass without a backdrop, for a window whose background the compositor blurs. Solid with reduceTransparency and increaseContrast
    readonly property bool glassHollow: glassFill < 0.94 && !reduceTransparency && !increaseContrast // What is behind the window counts: no shadow under the fill
    readonly property real glassFillThick: reduceTransparency || increaseContrast ? 1 : Math.max(0, Math.min(1, glassFill + 0.06 * Math.max(0, Math.min(1, (glassFill - 0.84) * 10)))) // Of menus, popovers, alerts, sheets, banners: solid at 0.94, the same as glassFill up to 0.84
    function springDamping(fraction: real): real { return fraction >= 1 ? fraction : Math.max(0.15, 1 - (1 - fraction) * springBounce); }

    // [light, dark, light + contrast, dark + contrast]
    readonly property var palette: ({
        red: ["#ff3b30", "#ff453a", "#d70015", "#ff6961"], orange: ["#ff9500", "#ff9f0a", "#c93400", "#ffb340"],
        yellow: ["#ffcc00", "#ffd60a", "#b25000", "#ffd426"], green: ["#34c759", "#30d158", "#248a3d", "#30db5b"],
        mint: ["#00c7be", "#63e6e2", "#0c817b", "#66d4cf"], teal: ["#30b0c7", "#40c8e0", "#008299", "#5de6ff"],
        cyan: ["#32ade6", "#64d2ff", "#0071a4", "#70d7ff"], blue: ["#007aff", "#0a84ff", "#0040dd", "#409cff"],
        indigo: ["#5856d6", "#5e5ce6", "#3634a3", "#7d7aff"], purple: ["#af52de", "#bf5af2", "#8944ab", "#da8fff"],
        pink: ["#ff2d55", "#ff375f", "#d30f45", "#ff6482"], brown: ["#a2845e", "#ac8e68", "#7f6545", "#b59469"],
        gray: ["#8e8e93", "#98989d", "#6c6c70", "#aeaeb2"]
    })
    function system(name: string): color {
        const set = palette[name] ?? palette.blue;
        return set[(increaseContrast ? 2 : 0) + (dark ? 1 : 0)];
    }
    readonly property color red: system("red")
    readonly property color orange: system("orange")
    readonly property color yellow: system("yellow")
    readonly property color green: system("green")
    readonly property color mint: system("mint")
    readonly property color teal: system("teal")
    readonly property color cyan: system("cyan")
    readonly property color blue: system("blue")
    readonly property color indigo: system("indigo")
    readonly property color purple: system("purple")
    readonly property color pink: system("pink")
    readonly property color brown: system("brown")
    readonly property color gray: system("gray")

    readonly property color accent: customAccent.a > 0 ? customAccent : system(accentName)
    readonly property color accentInk: onColor(accent)
    readonly property color destructive: own("destructive", red)
    readonly property color success: own("success", green)

    // Labels
    readonly property color label: own("label", dark ? "#f5f5f7" : "#1d1d1f")
    readonly property color label2: Qt.alpha(label, increaseContrast ? 0.85 : dark ? 0.66 : 0.64)
    readonly property color label3: Qt.alpha(label, increaseContrast ? 0.7 : dark ? 0.42 : 0.42)
    readonly property color label4: Qt.alpha(label, increaseContrast ? 0.45 : 0.22)
    readonly property color placeholder: Qt.alpha(label, increaseContrast ? 0.7 : 0.42)
    readonly property color link: own("link", system("blue"))

    // Surfaces. In dark mode a raised surface is lighter
    readonly property color windowBg: own("windowBg", dark ? "#1e1e20" : "#f2f2f5")
    readonly property color contentBg: own("contentBg", dark ? "#19191b" : "#ffffff") // Lists, tables, text
    readonly property color alternateRow: Qt.alpha(label, dark ? 0.045 : 0.035)
    readonly property color groupedBg: own("groupedBg", dark ? "#29292b" : "#ffffff") // Cards of a grouped form, GroupBox
    readonly property color raisedBg: own("raisedBg", dark ? "#2f2f32" : "#fafafc") // Menus, sheets, popovers without glass
    readonly property color controlBg: own("controlBg", dark ? "#3a3a3d" : "#ffffff") // Text fields
    readonly property color knob: "#ffffff"
    readonly property color segment: dark ? "#6b6b70" : "#ffffff"

    // Translucent fills for controls, over any surface
    readonly property color fill: Qt.alpha(label, increaseContrast ? 0.17 : dark ? 0.12 : 0.08)
    readonly property color fillHover: Qt.alpha(label, increaseContrast ? 0.23 : dark ? 0.17 : 0.12)
    readonly property color fillPressed: Qt.alpha(label, increaseContrast ? 0.32 : dark ? 0.25 : 0.2)
    readonly property color fill2: Qt.alpha(label, dark ? 0.08 : 0.05)
    readonly property color track: Qt.alpha(label, increaseContrast ? 0.35 : dark ? 0.24 : 0.18)
    function overPicture(fill: color): color { return mix(raisedBg, Qt.alpha(fill, 1), fill.a); } // The same fill, but nothing shows through
    readonly property color separator: Qt.alpha(label, increaseContrast ? 0.6 : dark ? 0.16 : 0.12)
    readonly property color controlBorder: Qt.alpha(label, increaseContrast ? 0.75 : dark ? 0.2 : 0.16)
    readonly property color focusRing: Qt.alpha(accent, increaseContrast ? 1 : 0.65)
    readonly property color selection: windowActive ? accent : Qt.alpha(label, dark ? 0.2 : 0.14)
    readonly property color selectionInk: windowActive ? accentInk : label
    readonly property color textSelection: Qt.alpha(accent, 0.38)
    readonly property color scrim: Qt.rgba(0, 0, 0, dark ? 0.45 : 0.22)
    readonly property color shadow: Qt.rgba(0, 0, 0, dark ? 0.5 : 0.25)
    readonly property real disabledOpacity: 0.4

    // What an action does, shown in color only while it is pressed: `intent` of a control, a toolbar item, an item of a group or a menu.
    // destructive: deletes, cannot be undone, stops something. change: alters, moves or archives what is there. create: adds, saves, confirms.
    // info: sends, opens, shows. "": no color, the usual case. For what matters, or the colors stop meaning anything
    // Without an own `intent` a control takes it from its symbol, see intentOf(). `intent: ""` keeps such a control without color
    property bool actionColors: true // The setting of the user. false: a press is gray everywhere, only what is red at rest stays red
    function intentColor(intent: string): color { return actionColors ? intentTone(intent) : "transparent"; } // Of a press
    function intentTone(intent: string): color { return ({ destructive: red, change: yellow, create: green, info: blue })[intent] ?? "transparent"; }
    // Behind white text the plain system red is too bright. Contrast is measured in tests/tst_danger.qml: at least 4.5
    readonly property color dangerFill: increaseContrast ? destructive : mix(destructive, "#000000", 0.33)
    /** Fill of a pressed row or action with an intent: the color, only as deep as its text needs */
    function intentFill(intent: string): color {
        if (intent === "destructive") return dangerFill;
        let c = intentTone(intent);
        for (let i = 0; i < 8 && onColor(c).hslLightness > 0.5 && 1.05 / (luminance(c) + 0.05) < 5; i++) c = mix(c, "#000000", 0.08);
        return c;
    }
    readonly property var intentIcons: {
        const map = {};
        for (const [intent, icons] of [
            ["destructive", "delete delete_forever delete_sweep remove remove_circle do_not_disturb_on playlist_remove person_remove group_remove bookmark_remove folder_delete scan_delete backspace_all power_settings_new restart_alt logout link_off"],
            ["change", "edit edit_note edit_square drive_file_rename_outline archive unarchive drive_file_move restore_from_trash restore_page undo folder_zip eject"],
            ["create", "add add_circle add_box add_photo_alternate create_new_folder note_add library_add playlist_add person_add group_add post_add bookmark_add add_link add_to_photos save save_as"],
            ["info", "send share ios_share reply reply_all forward forward_to_inbox upload cloud_upload upload_file download cloud_download"]
        ]) for (const icon of icons.split(" ")) map[icon] = intent;
        return map;
    }
    function intentOf(icon: var, role: var): string { return role === "destructive" ? "destructive" : role === "confirm" ? "create" : role ? "" : intentIcons[icon ?? ""] ?? ""; }
    function intentOfItem(item: var): string { return item?.intent ?? (item?.checked !== undefined || item?.items ? "" : intentOf(item?.icon, item?.role)); } // Of a menu, a group. A choice or a door is no action

    function luminance(c: color): real {
        const f = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
    }
    function onColor(c: color): color { // White, unless it would be hard to read
        const white = 1.05 / (luminance(c) + 0.05), black = (luminance(c) + 0.05) / 0.0623; // 0.0123 is the luminance of #1d1d1f
        return white >= (increaseContrast ? Math.min(4.5, black) : 3) ? "#ffffff" : "#1d1d1f";
    }
    function mix(a: color, b: color, amountOfB: real): color {
        const m = (x, y) => x + (y - x) * amountOfB;
        return Qt.rgba(m(a.r, b.r), m(a.g, b.g), m(a.b, b.b), m(a.a, b.a));
    }

    // Words of the kit itself are Ukrainian. Another language: `Theme.translate = text => dictionary[text] ?? text`, everything changes at once
    property var translate: null
    function tr(text: string): string { return translate ? translate(text) : qsTr(text); }

    // A better search than the one of the kit, for its lists: `Theme.search = (options, typed) => […]`, the best first. Forgives typos, for example
    property var search: null

    /** Writes a property of a control for the user and leaves the binding of the page alive: an assignment in JavaScript would throw it away.
     *  Only for typed properties, for `var` see SKeep. Sets at once, as an assignment does */
    function write(target: var, name: string, value: var): void {
        const pen = pens.pop() ?? maker.createObject(root); // A handler may write something else meanwhile
        pen.target = target; pen.property = name; pen.value = value;
        pen.start();
        pen.target = null; pen.value = undefined;
        pens.push(pen);
    }
    readonly property var pens: []
    readonly property Component maker: Component { PropertyAction {} } // Animations write past the binding

    // Type: the macOS styles. [size, line height, weight, emphasized weight]
    property string fontFamily: "Inter Variable"
    property bool fontVariable: true // False for a family that has no `wght` axis
    function fontWeight(weight: int): int { return fontVariable ? Math.min(weight, 600) : weight; } // Above 600 Qt makes it bold once more by itself
    function fontAxes(weight: int): var { return fontVariable && weight > 600 ? { wght: weight } : {}; }
    // The symbols. Own copy of the font: `Theme.symbolFont = loader.name` of a FontLoader. Empty: not installed, SIcon draws the common ones itself
    property string symbolFont: ["Material Symbols Rounded", "Material Symbols Outlined", "Material Symbols Sharp"].find(f => Qt.fontFamilies().includes(f)) ?? ""
    readonly property var symbolChars: ({ chevron_right: "›", chevron_left: "‹", keyboard_arrow_right: "›", keyboard_arrow_left: "‹", keyboard_arrow_down: "▾", keyboard_arrow_up: "▴", expand_more: "▾", expand_less: "▴",
        unfold_more: "↕", check: "✓", check_circle: "✓", close: "×", cancel: "×", add: "+", remove: "−", minimize: "−", search: "⌕", more_horiz: "…", more_vert: "⋮", info: "i", error: "!", warning: "⚠", star: "★", favorite: "♥",
        arrow_upward: "↑", arrow_downward: "↓", arrow_forward: "→", arrow_back: "←", keyboard_return: "↵", refresh: "↻", edit: "✎", play_arrow: "▶", pause: "Ⅱ", stop: "■", settings: "⚙", mail: "✉" })
    property string monoFamily: "JetBrainsMono Nerd Font"
    readonly property var textStyles: ({
        largeTitle: [26, 32, 400, 700], title: [22, 26, 400, 700], title2: [17, 22, 400, 700], title3: [15, 20, 400, 600],
        headline: [13, 16, 700, 800], body: [13, 16, 400, 600], callout: [12, 15, 400, 600], subheadline: [11, 14, 400, 600],
        footnote: [10, 13, 400, 600], caption: [10, 13, 400, 500], caption2: [10, 13, 500, 600]
    })
    function textSize(style: string): real { return Math.round((textStyles[style] ?? textStyles.body)[0] * textScale); }

    // ControlSize. Read with metrics(controlSize)
    readonly property var controlSizes: ({
        mini: { height: 18, padding: 8, font: 10, icon: 12, radius: 5, gap: 3 },
        small: { height: 22, padding: 10, font: 11, icon: 14, radius: 6, gap: 4 },
        regular: { height: 28, padding: 12, font: 13, icon: 16, radius: 8, gap: 5 },
        large: { height: 34, padding: 16, font: 13, icon: 18, radius: 17, gap: 6 },
        extraLarge: { height: 44, padding: 22, font: 15, icon: 21, radius: 22, gap: 7 }
    })
    function metrics(size: string): var {
        const m = controlSizes[size] ?? controlSizes.regular;
        return textScale === 1 && radiusScale === 1 ? m : { height: Math.round(m.height * Math.max(1, textScale * 0.94)), padding: m.padding, font: Math.round(m.font * textScale),
            icon: Math.round(m.icon * textScale), radius: m.radius * radiusScale, gap: m.gap };
    }
    readonly property QtObject radius: QtObject {
        readonly property real small: 6 * root.radiusScale
        readonly property real control: 8 * root.radiusScale
        readonly property real card: 12 * root.radiusScale
        readonly property real popup: 14 * root.radiusScale
        readonly property real sheet: 20 * root.radiusScale
        readonly property real window: 18 * root.radiusScale
    }
    function concentric(outer: real, gap: real): real { return Math.max(outer - gap, 0); }

    // One-off durations, for color and opacity only. Movement uses SSpring
    function duration(ms: real): real { return (reduceMotion ? Math.min(ms, 80) : ms) * slow; }
}
