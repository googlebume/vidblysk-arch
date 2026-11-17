pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.modules.common.functions

/**
 * Apple palettes. The Hyprland side (blur, shadows, animations) is in ~/.config/hypr/custom/apple.lua.
 * Values are hand-picked to match macOS: Linux has no API to read Apple's dynamic system colors.
 */
Singleton {
    id: root

    readonly property var accents: ({
        // [light, dark, light with increased contrast, dark with increased contrast]
        "blue": ["#007aff", "#0a84ff", "#0040dd", "#409cff"],
        "purple": ["#af52de", "#bf5af2", "#8944ab", "#da8fff"],
        "pink": ["#ff2d55", "#ff375f", "#d30f45", "#ff6482"],
        "red": ["#ff3b30", "#ff453a", "#d70015", "#ff6961"],
        "orange": ["#ff9500", "#ff9f0a", "#c93400", "#ffb340"],
        "yellow": ["#ffcc00", "#ffd60a", "#b25000", "#ffd426"],
        "green": ["#34c759", "#30d158", "#248a3d", "#30db5b"],
        "graphite": ["#8e8e93", "#98989d", "#6c6c70", "#aeaeb2"],
    })

    function accentColor(name: string, dark: bool, contrast: bool, wallpaperAccent: color): color {
        const set = root.accents[name];
        if (name.startsWith("#")) return ownAccent(name, dark, contrast);
        return set ? set[(contrast ? 2 : 0) + (dark ? 1 : 0)] : wallpaperAccent;
    }

    // A chosen color stays as it is, only with increased contrast it moves away from the background, as the ready ones do
    function ownAccent(name: string, dark: bool, contrast: bool): color {
        const chosen = Qt.color(name);
        return contrast ? ColorUtils.mix(chosen, dark ? "#ffffff" : "#000000", 0.8) : chosen;
    }

    function luminance(c: color): real {
        const f = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
    }

    // White unless it would be hard to read (yellow, green, orange...)
    function onAccent(accent: color, contrast: bool): color {
        return 1.05 / (luminance(accent) + 0.05) >= (contrast ? 4.5 : 3) ? "#ffffff" : "#1d1d1f";
    }

    // Fill of a glass button: the accent, deeper (or paler, under a dark label) until the label reads at 4.5 over `under`
    function glassTint(accent: color, label: color, under: color, alpha: real): color {
        const text = luminance(label);
        for (let shift = 0; ; shift += 0.02) {
            const deep = v => Math.pow(v, 1 + 3 * shift) * (1 - shift / 2); // Black alone would make it dull
            const tint = text > 0.5 ? Qt.rgba(deep(accent.r), deep(accent.g), deep(accent.b), 1) : ColorUtils.mix("#ffffff", accent, shift);
            const back = luminance(ColorUtils.mix(tint, under, alpha));
            if (shift >= 0.5 || (Math.max(text, back) + 0.05) / (Math.min(text, back) + 0.05) >= 4.5) return Qt.alpha(tint, alpha);
        }
    }

    // m3 role -> color. Only roles that differ from the generated Material theme.
    function palette(dark: bool, wallpaperAccent: color): var {
        const options = Config.options.appearance.apple;
        const contrast = options.increaseContrast;
        const accent = accentColor(options.accent, dark, contrast, wallpaperAccent);
        const neutrals = dark ? {
            background: "#1e1e20", surfaceDim: "#161618", surfaceBright: "#48484b",
            surfaceContainerLowest: "#161618", surfaceContainerLow: "#29292b", surfaceContainer: "#2d2d30",
            surfaceContainerHigh: "#37373a", surfaceContainerHighest: "#464649",
            onSurface: "#f5f5f7", onSurfaceVariant: contrast ? "#f5f5f7" : "#dfdfe4",
            outline: contrast ? "#d1d1d6" : "#b4b4bb", outlineVariant: contrast ? "#8e8e93" : "#4a4a4e",
            secondaryContainer: "#48484c",
            error: "#ff453a", errorContainer: "#5c211d", onErrorContainer: "#ffdad6",
            success: "#30d158", successContainer: "#1d4a2a", onSuccessContainer: "#c9f7d5",
        } : {
            background: "#f2f2f5", surfaceDim: "#e3e3e8", surfaceBright: "#ffffff",
            surfaceContainerLowest: "#ffffff", surfaceContainerLow: "#fbfbfd", surfaceContainer: "#ffffff",
            surfaceContainerHigh: "#fafafc", surfaceContainerHighest: "#e2e2e7",
            onSurface: "#1d1d1f", onSurfaceVariant: contrast ? "#1d1d1f" : "#333337",
            outline: contrast ? "#48484a" : "#5b5b61", outlineVariant: contrast ? "#6c6c70" : "#d1d1d6",
            secondaryContainer: "#dcdce1",
            error: "#d70015", errorContainer: "#ffdcd9", onErrorContainer: "#7a000c",
            success: "#248a3d", successContainer: "#d3f5dc", onSuccessContainer: "#0c4a1c",
        };
        const base = neutrals.background;
        const accentContainer = ColorUtils.mix(accent, base, dark ? 0.32 : 0.16);
        return Object.assign(neutrals, {
            surface: base, onBackground: neutrals.onSurface, surfaceVariant: neutrals.outlineVariant, surfaceTint: accent,
            primary: accent, onPrimary: onAccent(accent, contrast),
            primaryContainer: accentContainer, onPrimaryContainer: neutrals.onSurface,
            secondary: accent, onSecondary: onAccent(accent, contrast), onSecondaryContainer: neutrals.onSurface,
            tertiary: accent, onTertiary: onAccent(accent, contrast),
            tertiaryContainer: accentContainer, onTertiaryContainer: neutrals.onSurface,
            onError: "#ffffff", onSuccess: "#ffffff",
        });
    }
}
