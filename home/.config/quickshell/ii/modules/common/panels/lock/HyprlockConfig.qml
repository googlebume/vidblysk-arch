pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Makes hyprlock look like LockSurface.qml with the clock of ClockWidget.qml. Everything is a binding, so any change of the
 * settings, the wallpaper or the colors rewrites the file, and it stays for the next login, when hyprlock starts before the shell.
 * hypr/hyprlock/lock.sh runs it, or hyprlock.conf if this one is missing or broken.
 */
Scope {
    id: root

    property bool fingerprint: false

    readonly property string scripts: `${FileUtils.trimFileProtocol(Directories.config)}/hypr/hyprlock`
    readonly property string generated: `${FileUtils.trimFileProtocol(Directories.state)}/user/generated/hyprlock`
    readonly property var lock: Config.options.lock
    readonly property var clock: Config.options.background.widgets.clock
    readonly property var cookie: clock.cookie
    readonly property var colors: Appearance.colors

    // hyprlock measures in physical pixels, everything here is in logical ones of the first screen
    readonly property var screen: Quickshell.screens[0] ?? null
    readonly property real screenWidth: screen?.width ?? 1920
    readonly property real screenHeight: screen?.height ?? 1080
    readonly property real ratio: screen?.devicePixelRatio ?? 1

    // --- Text

    component TextStyle: QtObject {
        id: style
        property string family: Appearance.font.family.main
        property real size: Appearance.font.pixelSize.small
        property int weight: Font.Normal
        property var axes: ({})
        readonly property FontMetrics metrics: FontMetrics {
            font.family: style.family
            font.pixelSize: style.size
            font.weight: style.weight
            font.variableAxes: style.axes
        }
        readonly property real height: metrics.height
        function width(text: string): real {
            return metrics.advanceWidth(text);
        }
    }
    component IconStyle: TextStyle {
        property bool filled: true
        family: Appearance.font.family.iconMaterial
        weight: filled ? Font.DemiBold : Font.Normal
        axes: ({ "FILL": filled ? 1 : 0, "opsz": 24 }) // As in MaterialSymbol.qml
    }
    TextStyle { id: normalStyle; axes: Appearance.font.variableAxes.main }
    TextStyle { id: numberStyle; family: Appearance.font.family.numbers }
    IconStyle { id: iconStyle; size: Appearance.font.pixelSize.huge }
    IconStyle { id: outlineStyle; size: Appearance.font.pixelSize.huge; filled: false }
    IconStyle { id: buttonStyle; size: 22; filled: false }
    IconStyle { id: enterStyle; size: 24; filled: false }
    IconStyle { id: selectedStyle; size: 48 } // The circle in it is 40 px wide
    IconStyle { id: fingerprintStyle; size: Appearance.font.pixelSize.hugeass }
    TextStyle { id: appleDateStyle; size: 24; weight: Font.DemiBold; axes: Appearance.font.variableAxes.title }
    TextStyle { id: appleTimeStyle; size: 128; weight: Font.Light; axes: ({ "wght": 330 }) }
    TextStyle {
        id: digitalStyle
        readonly property var options: root.clock.digital.font
        family: options.family
        size: options.size
        weight: options.weight
        axes: ({ "wdth": options.width, "ROND": options.roundness })
    }
    TextStyle { id: digitalDateStyle; family: Appearance.font.family.expressive; size: 20 }
    TextStyle { id: digitalQuoteStyle; family: Appearance.font.family.expressive; size: Appearance.font.pixelSize.normal }
    TextStyle { id: statusStyle; family: Appearance.font.family.expressive; size: Appearance.font.pixelSize.large }
    TextStyle { id: quoteStyle; family: Appearance.font.family.reading; size: Appearance.font.pixelSize.large }

    function escaped(text: string): string { // For Pango markup inside a line of the config, where # starts a comment
        return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/'/g, "&apos;").replace(/\s+/g, " ").replace(/#/g, "##");
    }
    function markup(text: string, style: var, attributes = ""): string {
        // Pango fits the optical size to the text, Qt keeps the usual one
        const axes = Object.entries(Object.assign({ "opsz": 14 }, style.axes)).map(([axis, value]) => `${axis}=${value}`).join(",");
        return `<span font='${root.escaped(style.family)}, @${axes}' weight='${style.weight}' size='${Math.round(style.size * root.ratio * 768)}'${attributes}>${text}</span>`;
    }
    function rgba(color: color, opacity = 1): string {
        const c = Qt.color(color);
        return `rgba(${[c.r, c.g, c.b, c.a * opacity].map(part => Math.round(part * 255).toString(16).padStart(2, "0")).join("")})`;
    }

    function hex(color: color): string {
        return "##" + [color.r, color.g, color.b].map(part => Math.round(part * 255).toString(16).padStart(2, "0")).join("");
    }

    // --- Time

    // A day or a month by its number. The system often has no locale of the interface language, so `date` cannot name it
    function named(count: int, name: var, number: string): string {
        const names = Array.from({ length: count }, (_, i) => `'${name(i).replace(/'/g, "’")}'`).join(" ");
        return `$(set -- ${names}; shift ${number}; echo -n "$1")`;
    }
    // A format of Qt for the command `date`
    function strftime(format: string): string {
        const twelve = /ap/i.test(format);
        return format.replace(/'[^']*'|d{1,4}|M{1,4}|yyyy|yy|[Hh]{1,2}|m{1,2}|s{1,2}|ap|AP|[%"`$\\']/g, part => ({
            "d": "%-d", "dd": "%d", "ddd": root.named(7, i => Translation.locale.dayName(i, Locale.ShortFormat), "$(date +%w)"), "dddd": root.named(7, i => Translation.locale.dayName(i, Locale.LongFormat), "$(date +%w)"), "M": "%-m", "MM": "%m", "MMM": root.named(12, i => Translation.locale.monthName(i, Locale.ShortFormat), "$(($(date +%-m) - 1))"), "MMMM": root.named(12, i => Translation.locale.monthName(i, Locale.LongFormat), "$(($(date +%-m) - 1))"), "yy": "%y", "yyyy": "%Y",
            "H": "%-H", "HH": "%H", "h": twelve ? "%-I" : "%-H", "hh": twelve ? "%I" : "%H", "m": "%-M", "mm": "%M", "s": "%-S", "ss": "%S",
            "ap": "@half@", "AP": "@HALF@"
        })[part] ?? "");
    }
    function dated(format: string, style: var, period: int, half = true): string {
        const am = half ? Translation.locale.amText : "", pm = half ? Translation.locale.pmText : "";
        const command = (lower, upper) => `LC_ALL=${Translation.locale.name}.UTF-8 date +"${root.markup(root.strftime(format).replace(/@half@/g, lower).replace(/@HALF@/g, upper), style)}"`;
        const halves = /ap/i.test(format) ? `if [ $(date +%-H) -lt 12 ]; then ${command(am.toLowerCase(), am.toUpperCase())}; else ${command(pm.toLowerCase(), pm.toUpperCase())}; fi`
            : command("", "");
        return `cmd[update:${period}] ${halves}`;
    }
    function timed(format: string, style: var): string {
        return format === "hh:mm" ? root.markup("$TIME", style) : root.dated(format, style, 1000);
    }

    // --- Widgets. x is the center counted from the center of the screen, y is counted from the bottom, or from the top if it is negative

    function block(name: string, values: var): string {
        return `${name} {\n${Object.keys(values).map(key => `    ${key} = ${values[key]}`).join("\n")}\n}\n`;
    }
    function px(value: real): int {
        return Math.round(value * root.ratio);
    }
    function placed(x: real, y: real, z: int): var {
        return { position: `${root.px(x)}, ${root.px(y)}`, halign: "center", valign: y < 0 ? "top" : "bottom", zindex: z };
    }
    function label(text: string, style: var, color: color, x: real, y: real, extra = {}): string {
        return root.block("label", Object.assign({ text: text, color: root.rgba(color), font_size: 10 }, root.placed(x, y, 3), extra));
    }
    function raised(text: string, style: var, color: color, x: real, y: real, extra = {}): string { // ClockText.qml
        return root.label(text, style, root.colors.colShadow, x, y - 1, Object.assign({}, extra, { zindex: 2 })) + root.label(text, style, color, x, y, extra);
    }
    function shape(x: real, y: real, width: real, height: real, radius: int, fill: color, border: string, z: int, extra = {}): string {
        return root.block("shape", Object.assign({
            size: `${root.px(width) - 2}, ${root.px(height) - 2}`, rounding: radius < 0 ? -1 : root.px(radius), color: root.rgba(fill),
            border_size: 1, border_color: border
        }, root.placed(x, y, z), extra));
    }
    function rim(x: real, y: real, width: real, height: real, strength: real, z = 1): string { // The still light of GlassRim.qml
        const options = Appearance.appleOptions;
        if (!options.specular || options.increaseContrast) return "";
        const light = share => root.rgba("#ffffff", strength * share);
        return root.shape(x, y, width, height, -1, "transparent", `${light(0.97)} ${light(0.5)} ${light(0.59)} 270deg`, z);
    }

    readonly property real rimStrength: Appearance.m3colors.darkmode ? 0.42 : 0.9
    readonly property real barBottom: 72
    readonly property real barHeight: 56
    function inBar(style: var): real { // y of a text in the middle of the bar
        return root.barBottom + Math.floor((root.barHeight - style.height) / 2);
    }
    readonly property color islandColor: { // With the light that glass adds, and without the shadow that hyprlock draws under it too
        const base = root.colors.colLayer0, light = (Appearance.m3colors.darkmode ? 0.06 : 0.6) * (1 - base.a), alpha = base.a + light;
        const lit = part => (part * base.a + light) / Math.max(alpha, 0.01);
        return Qt.rgba(lit(base.r), lit(base.g), lit(base.b), alpha);
    }
    function island(x: real, width: real): string { // Toolbar.qml
        const shadow = Appearance.shadowsEnabled ? {
            shadow_passes: 2, shadow_size: 3, shadow_color: root.rgba("#000000", (Appearance.m3colors.darkmode ? 0.33 : 0.2) * Appearance.shadowStrength), shadow_boost: 1
        } : {};
        return root.shape(x, root.barBottom, width, root.barHeight, -1, root.islandColor, root.rgba(root.colors.colLayer0Border), 0, shadow)
            + root.rim(x, root.barBottom + 1, width - 2, root.barHeight - 2, root.rimStrength);
    }

    readonly property string bar: {
        const subtle = root.colors.colOnSurfaceVariant;
        let out = "";

        // The password
        const finger = root.fingerprint ? 10 + fingerprintStyle.size + 6 + 4 : 0;
        const width = 8 + finger + 200 + 4 + 40 + 8;
        const fieldLeft = -width / 2 + 8 + finger;
        out += root.island(0, width) + root.rim(fieldLeft + 100, root.barBottom + 8, 200, 40, Appearance.m3colors.darkmode ? 0.3 : 0.45);
        if (root.fingerprint)
            out += root.label(root.markup("fingerprint", fingerprintStyle), fingerprintStyle, subtle, fieldLeft - 10 - fingerprintStyle.size / 2, root.inBar(fingerprintStyle));
        // hyprlock centers the hint, so an invisible tail keeps it on the left. Pango drops the half of the spacing after the last letter
        const hint = text => {
            const tail = Math.max(1, 200 - 28 - normalStyle.width(text));
            return root.markup(root.escaped(text), normalStyle, ` foreground='${root.hex(root.colors.colSubtext)}'`)
                + `<span size='1024' letter_spacing='${Math.round(tail * root.ratio * 2048)}'>\u00a0</span>`;
        };
        const field = root.px(28);
        out += root.block("input-field", Object.assign(root.placed(fieldLeft + 100, root.barBottom + 14, 4), {
            size: `${root.px(200)}, ${field}`, outline_thickness: 0, rounding: 0, inner_color: "rgba(00000000)", outer_color: "rgba(00000000)",
            check_color: "rgba(00000000)", fail_color: "rgba(00000000)", capslock_color: "rgba(00000000)", font_color: root.rgba(root.colors.colOnLayer1),
            dots_size: (8 * root.ratio / field).toFixed(3), dots_spacing: 0.2, dots_center: false, fade_on_empty: false,
            placeholder_text: hint(Translation.tr("Enter the password")), fail_text: hint(Translation.tr("Incorrect password"))
        }));
        const enterX = width / 2 - 8 - 20;
        const enter = icon => root.markup(icon, enterStyle);
        out += root.shape(enterX, root.barBottom + 8, 40, 40, -1, root.colors.colPrimary, root.rgba(root.colors.colPrimary), 1)
            + root.rim(enterX, root.barBottom + 8, 40, 40, root.rimStrength, 2)
            + root.label(root.lock.security.requirePasswordToPower
                ? `cmd[update:0:1] case $(cat $XDG_RUNTIME_DIR/ii-lock-action 2>/dev/null) in poweroff) echo "${enter("power_settings_new")}";; reboot) echo "${enter("restart_alt")}";; *) echo "${enter("arrow_right_alt")}";; esac`
                : enter("arrow_right_alt"), enterStyle, root.colors.colOnPrimary, enterX, root.inBar(enterStyle));

        // Who and which keyboard layout
        const name = normalStyle.width(SystemInfo.username);
        const codes = HyprlandXkb.layoutCodes;
        const code = Math.max(0, ...codes.map(code => normalStyle.width(code)));
        const leftWidth = 102 + name + code;
        const left = -width / 2 - 10 - leftWidth;
        out += root.island(left + leftWidth / 2, leftWidth)
            + root.label(root.markup("account_circle", iconStyle), iconStyle, subtle, left + 16 + 11, root.inBar(iconStyle))
            + root.label(root.markup("$USER", normalStyle), normalStyle, subtle, left + 40.5 + name / 2, root.inBar(normalStyle))
            + root.label(root.markup("keyboard_alt", iconStyle), iconStyle, subtle, left + 56 + name + 11, root.inBar(iconStyle))
            + root.label(root.markup(`$LAYOUT[${codes.join(",")}]`, normalStyle), normalStyle, subtle, left + 86 + name + code / 2, root.inBar(normalStyle));

        // Battery and power
        const level = Battery.available ? 50 + numberStyle.width("88") : 0;
        const rightWidth = 144 + level;
        const right = width / 2 + 10;
        out += root.island(right + rightWidth / 2, rightWidth);
        if (Battery.available) {
            const status = (what, style) => `cmd[update:5000] ${root.markup(`$(${root.scripts}/status.sh ${what} ${Config.options.battery.low} "${root.hex(root.colors.colError)}")`, style)}`;
            const shown = (what, style) => status(what, style).replace(/\] (.*)$/, (_, text) => `] echo "${text.replace(/"/g, '\\"').replace(/\\"(##\w+)\\"/, "'$1'")}"`);
            out += root.label(shown("icon", iconStyle), iconStyle, subtle, right + 18 + 11, root.inBar(iconStyle))
                + root.label(shown("level", numberStyle), numberStyle, subtle, right + 44 + numberStyle.width("88") / 2, root.inBar(numberStyle));
        }
        const buttons = [["dark_mode", "suspend"], ["power_settings_new", "poweroff"], ["restart_alt", "reboot"]];
        buttons.forEach(([icon, action], i) => {
            const x = right + 8 + level + 20 + i * 44;
            const asks = action !== "suspend" && root.lock.security.requirePasswordToPower;
            if (asks) out += root.label(`cmd[update:0:1] [ "$(cat $XDG_RUNTIME_DIR/ii-lock-action 2>/dev/null)" = ${action} ] && echo "${root.markup("circle", selectedStyle)}"`,
                selectedStyle, root.colors.colSecondaryContainerGlass, x, root.inBar(selectedStyle), { zindex: 2 });
            out += root.label(root.markup(icon, buttonStyle), buttonStyle, subtle, x, root.inBar(buttonStyle))
                + root.shape(x, root.barBottom + 8, 40, 40, -1, "transparent", "rgba(00000000)", 5, { onclick: `${root.scripts}/lock.sh ${asks ? "after" : "now"} ${action}` });
        });

        // The shell's lock screen has no such line, but without it a wrong password is a riddle
        return out + root.label(`cmd[update:1000] ${root.scripts}/check-capslock.sh "${root.markup(root.escaped(Translation.tr("Caps Lock is on")), normalStyle)}"`,
            normalStyle, root.colors.colOnLayer0, 0, root.barBottom + root.barHeight + 12);
    }

    // --- Clock

    readonly property var place: GlobalStates.lockClock ?? ({ x: 0, y: 0, onDark: true }) // Where ClockWidget has put it
    readonly property bool apple: root.lock.centerClock
    readonly property bool cookieLook: root.clock.styleLocked === "cookie" && !root.apple
    readonly property string quote: root.clock.quote.enable ? root.clock.quote.text : ""
    readonly property color colText: root.lock.blur.enable ? root.colors.colOnLayer0 : ColorUtils.colorWithLightness(root.colors.colPrimary, root.place.onDark ? 0.8 : 0.12)

    readonly property string clockText: {
        if (!root.clock.enable) return "";
        const format = Config.options.time.format, dateFormat = Config.options.time.dateFormat;
        const lines = []; // text, style, how far the next one overlaps it, width
        let gap = 0;
        const now = text => Translation.locale.toString(new Date(), text);
        if (root.apple) {
            lines.push([root.dated(dateFormat, appleDateStyle, 10000), appleDateStyle, 6, appleDateStyle.width(now(dateFormat))]);
            lines.push([root.timed(format, appleTimeStyle), appleTimeStyle, 0, appleTimeStyle.width(now(format))]);
        } else if (!root.cookieLook) {
            const digital = root.clock.digital;
            const hours = format.split(":")[0].replace(/^h$/, "hh") + (/ap/.test(format) ? "ap" : /AP/.test(format) ? "AP" : "");
            if (digital.vertical) {
                lines.push([root.dated(hours, digitalStyle, 1000, false), digitalStyle, 36, digitalStyle.width("88")]);
                lines.push([root.dated("mm", digitalStyle, 1000), digitalStyle, 0, digitalStyle.width("88")]);
            } else {
                lines.push([root.timed(format, digitalStyle), digitalStyle, 0, digitalStyle.width(now(format))]);
            }
            if (digital.showDate) {
                lines[lines.length - 1][2] += 16;
                lines.push([root.dated(dateFormat, digitalDateStyle, 10000), digitalDateStyle, 0, digitalDateStyle.width(now(dateFormat))]);
            }
            if (root.quote) {
                lines[lines.length - 1][2] -= 4;
                lines.push([root.markup(root.escaped(root.quote), digitalQuoteStyle), digitalQuoteStyle, 0, digitalQuoteStyle.width(root.quote)]);
            }
        }
        const quoteWidth = quoteStyle.width(root.quote) + 22 + 4 + 16, quoteHeight = Math.max(quoteStyle.height, outlineStyle.height) + 8;
        const width = root.cookieLook ? Math.max(230, root.quote ? quoteWidth : 0) : Math.max(...lines.map(line => line[3]));
        const height = root.cookieLook ? 230 + (root.quote ? 10 + quoteHeight : 0) : lines.reduce((sum, line) => sum + line[1].height - line[2], 0);
        const locked = Translation.tr("Locked");
        const textWidth = statusStyle.width(locked), row = 22 + 4 + textWidth;
        const column = Math.max(width, root.lock.showLockedText ? row + 40 : 0);
        const statusHeight = Math.max(statusStyle.height, outlineStyle.height);
        const whole = height + 10 + (root.lock.showLockedText ? statusHeight + 10 : 0);
        const left = root.lock.centerClock ? (root.screenWidth - column) / 2 : Math.max(0, Math.min(root.place.x, root.screenWidth - column));
        const top = root.apple ? root.screenHeight * 0.1 : Math.max(0, Math.min(root.place.y, root.screenHeight - whole));
        const center = left + column / 2 - root.screenWidth / 2;
        const side = root.lock.centerClock || root.clock.digital.vertical || !root.clock.digital.adaptiveAlignment ? 0
            : left < root.screenWidth / 3 ? -1 : left > root.screenWidth * 2 / 3 ? 1 : 0;

        let out = "", y = top;
        lines.forEach(([text, style, overlap, lineWidth], i) => {
            const x = i === 0 ? center : center + side * (width - lineWidth) / 2;
            out += root.raised(text, style, root.colText, x, -y);
            y += style.height - overlap;
        });
        if (root.cookieLook) {
            const seconds = Config.options.time.secondPrecision && (root.cookie.secondHandStyle !== "hide" || root.cookie.dateStyle === "border");
            const picture = `${Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"}/ii-lock-clock.png`;
            out += root.block("image", Object.assign(root.placed(center, -(top - 10), 1), {
                path: picture, size: root.px(250), rounding: 0, border_size: 0, reload_time: seconds ? 1 : 2, reload_cmd: `${root.scripts}/clock.sh`
            }));
            y += 230;
            if (root.quote) {
                y += 10;
                const color = root.colors.colOnSecondaryContainer;
                out += root.shape(center, -y, quoteWidth, quoteHeight, Appearance.rounding.small, root.colors.colSecondaryContainer, root.rgba(root.colors.colSecondaryContainer), 1)
                    + root.label(root.markup("format_quote", outlineStyle), outlineStyle, color, center - quoteWidth / 2 + 8 + 11, -(y + 4))
                    + root.label(root.markup(root.escaped(root.quote), quoteStyle), quoteStyle, color, center + 13, -(y + 4));
                y += quoteHeight;
            }
        }
        if (root.lock.showLockedText) {
            const color = root.cookieLook ? root.colors.colOnSecondaryContainer : root.colText;
            y += 10;
            if (root.cookieLook) out += root.shape(center, -y, row + 40, statusHeight + 10, Appearance.rounding.small, root.colors.colSecondaryContainer, root.rgba(root.colors.colSecondaryContainer), 1);
            out += root.raised(root.markup("lock", outlineStyle), outlineStyle, color, center - row / 2 + 11, -(y + 5 + (statusHeight - outlineStyle.height) / 2))
                + root.raised(root.markup(root.escaped(locked), statusStyle), statusStyle, color, center + row / 2 - textWidth / 2, -(y + 5 + (statusHeight - statusStyle.height) / 2));
        }
        return out;
    }

    // --- The clock with hands, a drawing with marks that clock.sh fills in. Sizes are those of CookieClock.qml and its parts

    MaterialCookie { id: cookieShape; sides: root.cookie.sides }
    MaterialShape { id: dayShape; shape: MaterialShape.Shape.Pentagon; implicitSize: 64 }
    MaterialShape { id: monthShape; shape: MaterialShape.Shape.Pill; implicitSize: 64 }
    TextStyle { id: digitsStyle; family: Appearance.font.family.expressive; weight: Font.Bold; size: root.cookie.hourMarks ? 40 : 68 }
    TextStyle { id: halfStyle; family: Appearance.font.family.expressive; weight: Font.Bold; size: root.cookie.hourMarks ? 20 : 26 }
    TextStyle { id: bubbleStyle; family: Appearance.font.family.expressive; weight: Font.Black; size: 30 }
    TextStyle { id: rectDateStyle; family: Appearance.font.family.expressive; weight: 1000; size: 20 }
    TextStyle { id: ringStyle; family: Appearance.font.family.title; size: 30; axes: Appearance.font.variableAxes.title }
    TextStyle { id: hourNumberStyle; family: Appearance.font.family.reading; weight: Font.Black; size: 80 }

    readonly property string clockSvg: {
        if (!root.clock.enable || !root.cookieLook) return "";
        const back = root.colors.colPrimaryContainer;
        const onBack = ColorUtils.mix(root.colors.colSecondary, back, 0.15);
        const info = ColorUtils.mix(root.colors.colPrimary, back, 0.55);
        const hourColor = root.colors.colPrimary, minuteColor = root.colors.colTertiary;
        const paint = color => `fill='rgb(${[color.r, color.g, color.b].map(part => Math.round(part * 255)).join(",")})' fill-opacity='${color.a.toFixed(3)}'`;
        const font = style => `font-family='${style.family.replace(/[<>&']/g, "")}' font-size='${style.size}' font-weight='${style.axes.wght ?? style.weight}' text-anchor='middle'`;
        const middle = (style, y) => (y - style.height / 2 + style.metrics.ascent).toFixed(2);
        const write = (text, style, color, x, y) => `<text x='${x}' y='${middle(style, y)}' ${font(style)} ${paint(color)}>${text}</text>`;
        const rect = (x, y, w, h, r, color, extra = "") => `<rect x='${x}' y='${y}' width='${w}' height='${h}' rx='${Math.min(r, w / 2, h / 2)}' ${paint(color)} ${extra}/>`;
        const turned = (angle, what) => `<g transform='rotate(${angle} 115 115)'>${what}</g>`;
        const around = (count, what) => Array.from({ length: count }, (_, i) => turned(360 / count * i, what)).join("");
        const outline = (polygon, x, y, size, color) => {
            const at = (px, py) => `${(x + px * size).toFixed(2)} ${(y + py * size).toFixed(2)}`;
            const cubics = polygon.cubics;
            return `<path d='M${at(cubics[0].anchor0X, cubics[0].anchor0Y)}${cubics.map(c => `C${at(c.control0X, c.control0Y)} ${at(c.control1X, c.control1Y)} ${at(c.anchor1X, c.anchor1Y)}`).join("")}Z' ${paint(color)}/>`;
        };
        const options = root.cookie;
        let out = "";

        const shadow = Appearance.shadowsEnabled ? 0.21 * Appearance.shadowStrength : 0;
        out += `<filter id='shadow' x='-10%' y='-10%' width='120%' height='120%'><feGaussianBlur in='SourceAlpha' stdDeviation='2.7'/><feComponentTransfer><feFuncA type='linear' slope='${shadow}'/></feComponentTransfer><feMerge><feMergeNode/><feMergeNode in='SourceGraphic'/></feMerge></filter><g filter='url(#shadow)'>`;
        if (options.useSineCookie) { // SineCookie.qml
            const wave = 230 / 50, points = [];
            for (let i = 0; i < 360; i++) {
                const angle = i / 180 * Math.PI, radius = 115 - wave + Math.sin(angle * options.sides + Math.PI / 2) * wave;
                points.push(`${(115 + Math.cos(angle) * radius).toFixed(2)},${(115 + Math.sin(angle) * radius).toFixed(2)}`);
            }
            out += `<polygon points='${points.join(" ")}' ${paint(back)}/>`;
        } else out += outline(cookieShape.roundedPolygon, 0, 0, 230, back);
        out += "</g>";

        if (options.dialNumberStyle === "dots") out += around(12, rect(22, 109, 12, 12, 6, onBack));
        else if (options.dialNumberStyle === "full") out += around(12, rect(22, 113, 18, 4, 2, onBack)) + around(60, rect(22, 114, 7, 2, 1, onBack));
        else if (options.dialNumberStyle === "numbers") out += write(12, hourNumberStyle, onBack, 115, 50) + write(3, hourNumberStyle, onBack, 180, 115)
            + write(6, hourNumberStyle, onBack, 115, 180) + write(9, hourNumberStyle, onBack, 50, 115);
        if (options.hourMarks) out += rect(47.5, 47.5, 135, 135, 67.5, onBack) + around(12, rect(55.5, 113, 12, 4, 2, ColorUtils.mix(info, onBack, 0.5)));

        const format = Config.options.time.format, half = /ap/i.test(format);
        if (options.timeIndicators) {
            const parts = [[half ? "@hh@" : "@HH@", digitsStyle], ["@mm@", digitsStyle]].concat(half ? [["@half@", halfStyle]] : []);
            let y = 115 - (parts.reduce((sum, part) => sum + part[1].height, 0) - 16 * (parts.length - 1)) / 2;
            for (const [text, style] of parts) {
                out += write(text, style, info, 115, y + style.height / 2);
                y += style.height - 16;
            }
        }

        const hollow = options.hourHandStyle === "hollow", classicHour = options.hourHandStyle === "classic";
        const hourHand = options.hourHandStyle === "hide" ? "" : turned("@hour@", hollow
            ? rect(107, 107, 68, 16, 8, Qt.rgba(0, 0, 0, 0), `stroke-width='4' ${paint(hourColor).replace(/fill/g, "stroke")}`)
            : classicHour ? rect(90, 111, 72, 8, 2, hourColor) : rect(105, 105, 72, 20, 10, hourColor));
        if (hollow) out += hourHand;
        if (options.dateStyle === "bubble") out += outline(dayShape.roundedPolygon, 0, 0, 64, root.colors.colTertiaryContainer) + write("@d@", bubbleStyle, root.colors.colOnTertiaryContainer, 32, 32)
            + outline(monthShape.roundedPolygon, 166, 166, 64, root.colors.colSecondaryContainer) + write("@MM@", bubbleStyle, root.colors.colOnSecondaryContainer, 198, 198);
        else if (options.dateStyle === "rect") out += rect(175, 100, 45, 30, Appearance.rounding.small, ColorUtils.mix(info, root.colors.colSecondaryContainerHover, 0.5))
            + write("@dd@", rectDateStyle, root.colors.colSecondaryHover, 197.5, 115);
        else if (options.dateStyle === "border") out += "@ring@";
        const minuteWidth = ({ bold: 20, medium: 12 })[options.minuteHandStyle] ?? 5, classic = options.minuteHandStyle === "classic";
        if (options.minuteHandStyle !== "hide")
            out += turned("@minute@", rect(115 - minuteWidth / 2 - (classic ? 15 : 0), 115 - minuteWidth / 2, 95, minuteWidth, classic ? 2 : minuteWidth / 2, minuteColor));
        if (!hollow) out += hourHand;
        // Without seconds in the settings there is no @second@, and the picture changes once a minute
        const ringTurns = options.dateStyle === "border" && Config.options.time.secondPrecision ? "<!--@second@-->" : "";
        if (Config.options.time.secondPrecision && options.secondHandStyle !== "hide")
            out += turned("@second@", options.secondHandStyle === "dot" ? rect(30, 105, 20, 20, 10, hourColor)
                : rect(10, 114, 95, 2, 1, hourColor) + (options.secondHandStyle === "classic" ? rect(40, 108, 14, 14, 7, hourColor) : ""));
        if (options.minuteHandStyle !== "bold") out += rect(112, 112, 6, 6, 3, options.minuteHandStyle === "medium" ? back : minuteColor);

        const text = half => (/AP/.test(format) ? half.toUpperCase() : half.toLowerCase()).replace(/[<>&"]/g, "");
        const ring = `x='115' y='${middle(ringStyle, 25)}' ${font(ringStyle)} ${paint(info)}`;
        return `<svg xmlns='http://www.w3.org/2000/svg' width='${root.px(250)}' height='${root.px(250)}' viewBox='-10 -10 250 250' data-locale="${Translation.locale.name}" `
            + `data-AM="${text(Translation.locale.amText)}" data-PM="${text(Translation.locale.pmText)}" data-ring="${ring}">${ringTurns}${out}</svg>`;
    }

    // --- Wallpaper. hyprlock can neither zoom nor blur as much, so save.sh prepares the picture

    readonly property bool wallpaperHidden: { // As in Background.qml
        const safety = Config.options.workSafety, has = (text, words) => StringUtils.stringListContainsSubstring(text.toLowerCase(), words);
        return safety.enable.wallpaper && has(root.wallpaper, safety.triggerCondition.fileKeywords) && has(Network.networkName, safety.triggerCondition.networkNameKeywords);
    }
    readonly property string wallpaper: {
        const background = Config.options.background;
        return /\.(mp4|webm|mkv|avi|mov)$/.test(background.wallpaperPath) ? background.thumbnailPath : background.wallpaperPath;
    }
    readonly property var picture: {
        const image = MenuBar.wallpaperSize, parallax = Config.options.background.parallax, blur = root.lock.blur;
        if (!(image.width > 0 && image.height > 0)) return null;
        const zoom = blur.enable ? blur.extraZoom : 1;
        const scale = Math.max(root.screenWidth / image.width, root.screenHeight / image.height) * Math.max(1, parallax.workspaceZoom);
        // The lock screen is on an empty workspace after all the others, so the wallpaper has moved to its end
        const vertical = Appearance.wallpaperMovesVertically(image.width, image.height);
        const part = (full, seen, moves) => {
            const start = (full * scale - seen) * (parallax.enableWorkspace && moves ? 1 : 0.5);
            return [seen / zoom / scale, ((start - full * scale / 2) / zoom + full * scale / 2) / scale].map(Math.round);
        };
        const [width, x] = part(image.width, root.screenWidth, !vertical), [height, y] = part(image.height, root.screenHeight, vertical);
        const sigma = blur.enable ? (blur.radius + 1) / 3.33 * zoom * root.ratio : 0; // How GaussianBlur counts it
        return [`${root.px(root.screenWidth)}x${root.px(root.screenHeight)}`, `${width}x${height}+${Math.max(0, x)}+${Math.max(0, y)}`, `${Math.round(sigma)}`];
    }
    readonly property string background: {
        const veil = ColorUtils.transparentize(root.colors.colLayer0Base, 0.5);
        const base = root.wallpaperHidden ? ColorUtils.mix(root.colors.colLayer0Base, root.colors.colPrimary, 0.75) : root.colors.colLayer0Base;
        return root.block("background", Object.assign({ color: root.rgba(base), blur_passes: 0, zindex: -3 }, root.wallpaperHidden ? {} : { path: `${root.generated}/background.png` }))
            + (root.lock.blur.enable ? root.block("shape", { size: "100%, 100%", rounding: 0, color: root.rgba(veil), zindex: -2 }) : "");
    }

    readonly property string text: "# Written by HyprlockConfig.qml of the shell, changes will be lost\n"
        + root.block("general", { fail_timeout: 5000 })
        + root.block("animations", { enabled: Appearance.animationsEnabled, animation: `fade, 1, ${Math.max(1, Math.round(Appearance.duration(400) / 100))}, default` })
        // The keyring opens with the password in /etc/pam.d/hyprlock, but not in the common "login"
        + (root.lock.security.unlockKeyring ? "" : "auth:pam:module = login\n")
        + (root.fingerprint ? "auth:fingerprint:enabled = true\n" : "")
        + root.background + root.clockText + root.bar + "# end"

    // --- Saving

    readonly property bool ready: Config.ready && root.picture !== null && (GlobalStates.lockClock !== undefined || root.apple || !root.clock.enable) && SystemInfo.username !== "user" && HyprlandXkb.layoutCodes.length > 0
    readonly property var result: ready ? [root.wallpaper, ...root.picture, root.text, root.clockSvg] : null
    onResultChanged: if (root.result) saveTimer.restart()

    Timer {
        id: saveTimer
        interval: 700 // Theme changes and sliders come in series
        onTriggered: {
            if (save.running) return saveTimer.restart();
            save.exec({
                command: [`${root.scripts}/save.sh`, ...root.result.slice(0, 4)],
                environment: ({ "CONF": root.result[4], "CLOCK": root.result[5] })
            });
        }
    }
    Process {
        id: save
        onExited: exitCode => {
            if (exitCode !== 0) console.warn("[HyprlockConfig] save.sh failed with code", exitCode);
        }
    }
}
