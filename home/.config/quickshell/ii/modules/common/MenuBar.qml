pragma Singleton
import QtQuick
import Quickshell

/**
 * Colors of the macOS menu bar. On a clear bar they come from the strip of the wallpaper under it: white or black ink,
 * and, when neither has enough contrast with all of the strip, just as much shade as is missing.
 */
Singleton {
    id: root
    readonly property string style: Appearance.appleOptions.increaseContrast ? "glass" : Appearance.appleOptions.menuBarStyle // glass, tinted, clear
    readonly property bool clear: style === "clear" && !Config.options.bar.vertical // The vertical bar is always glass

    property size wallpaperSize // Set by Background.qml
    // Also set there: the file that is on the screen, mostly a copy as big as the screen. The original would take tens of MB to read
    property string picture
    property size pictureSize
    property real wallpaperZoom: Config.options.background.parallax.workspaceZoom // Too, once the slider stops
    readonly property real minContrast: 5

    readonly property var choice: {
        const strip = quantizer.colors;
        // Not measured (yet): what the theme uses, on a shade that is enough for most wallpapers
        if (!clear || strip.length === 0) return { white: Appearance.m3colors.darkmode, shade: 0.5 };
        const forWhite = missingShade(strip, true), forBlack = missingShade(strip, false);
        return forWhite <= forBlack ? { white: true, shade: forWhite } : { white: false, shade: forBlack };
    }
    readonly property bool whiteInk: choice.white
    readonly property color ink: !clear ? Appearance.colors.colOnLayer0 : whiteInk ? "#ffffff" : "#000000"
    readonly property color subtleInk: clear ? ink : Appearance.colors.colOnLayer1
    readonly property color shadeColor: whiteInk ? "#000000" : "#ffffff"
    readonly property real shade: choice.shade
    // Lifts white text off small bright details
    readonly property int textStyle: clear && whiteInk ? Text.Raised : Text.Normal
    readonly property color textShadow: Qt.rgba(0, 0, 0, 0.4)

    function luminance(r: real, g: real, b: real): real {
        const linear = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b);
    }
    function missingShade(strip: var, white: bool): real {
        const base = white ? 0 : 1;
        for (let shade = 0; shade < 0.9; shade += 0.04) {
            const mix = v => v * (1 - shade) + base * shade;
            const enough = strip.every(c => {
                const l = luminance(mix(c.r), mix(c.g), mix(c.b));
                return (white ? 1.05 / (l + 0.05) : (l + 0.05) / 0.05) >= minContrast;
            });
            if (enough) return shade;
        }
        return 0.9;
    }

    ColorQuantizer {
        id: quantizer
        readonly property bool ready: root.clear && root.picture !== "" && root.pictureSize.width > 0
        source: ready ? Qt.resolvedUrl(root.picture) : ""
        depth: 4
        rescaleSize: 128
        imageRect: { // Same geometry as in Background.qml, the whole width because the wallpaper slides sideways
            const w = root.pictureSize.width, h = root.pictureSize.height, screen = Quickshell.screens[0];
            if (!ready || !screen) return Qt.rect(0, 0, 0, 0);
            const scale = Math.max(screen.width / w, screen.height / h) * root.wallpaperZoom;
            const hidden = Math.max(0, h - screen.height / scale), bar = Appearance.sizes.barHeight / scale;
            const slides = Appearance.wallpaperMovesVertically(w, h);
            const top = (slides ? 0 : hidden / 2) + (Config.options.bar.bottom ? screen.height / scale - bar : 0);
            return Qt.rect(0, Math.floor(top), w, Math.ceil(bar + (slides ? hidden : 0)));
        }
    }
}
