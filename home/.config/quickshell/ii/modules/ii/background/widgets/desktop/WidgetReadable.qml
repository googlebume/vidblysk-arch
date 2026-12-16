import qs.kit
import QtQuick

/**
 * Turns WidgetInk on where the text of the theme can't be read: without a background, and on one so clear that the wallpaper decides.
 * A dark theme on a bright wallpaper then gets dark text, a light theme on a dark one gets light text. A background in a dark theme never needs it: see WidgetBackground.
 */
Loader {
    id: root
    required property Item content // What is drawn
    required property var widget // The WidgetContent. In the gallery it is of a type of its own, see WidgetSample
    property bool wanted: true
    required property var look // DesktopWidgets.lookOf
    required property Item backdrop // null: the background is solid
    readonly property bool plain: look.style === "none"
    readonly property real cover: plain ? 0 : backdrop === null || Theme.reduceTransparency || Theme.increaseContrast ? 1 : 1 - look.transparency / 100
    readonly property color paper: "#f6f6f8" // As in WidgetPlate
    readonly property real luminance: { // Of the wallpaper with the background over it, -1: not known
        if (tone.luminance < 0) return -1;
        const l = tone.luminance, seen = l <= 0.0031308 ? l * 12.92 : 1.055 * Math.pow(l, 1 / 2.4) - 0.055;
        const mixed = seen * (1 - cover) + paper.g * cover;
        return mixed <= 0.04045 ? mixed / 12.92 : Math.pow((mixed + 0.055) / 1.055, 2.4);
    }
    readonly property bool dark: luminance < 0 ? !Theme.dark : luminance >= 0.18 // The text. There black and white are read equally well
    readonly property bool asks: wanted && !!widget && !widget.bare && cover < 1 && (plain || !Theme.dark)
    active: asks && (plain || dark === Theme.dark)
    sourceComponent: WidgetInk {
        content: root.content
        dark: root.dark
        edge: root.plain ? 0.5 : 0.2 * (1 - root.cover) // On a background it would be seen as a halo
        picture: root.widget?.picture ?? null
        vivid: root.widget?.vivid ?? []
    }
    WallpaperTone { id: tone; anchors.fill: parent; wanted: root.asks }
}
