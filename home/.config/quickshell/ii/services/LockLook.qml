pragma Singleton
import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Io

/** What is behind the lock screen. Both lock screens, the place of the clock and the preview in the settings take it from here. */
Singleton {
    id: root
    readonly property var options: Config.options.lock.background
    readonly property string picture: options.source === "picture" ? FileUtils.trimFileProtocol(options.picture) : ""
    property string measured: "" // Which picture `pictureSize` is of
    property size pictureSize: Qt.size(0, 0) // Empty: there is no such picture
    readonly property bool known: picture === "" || measured === picture
    readonly property bool missing: picture !== "" && known && pictureSize.width <= 0

    readonly property string kind: options.source === "color" ? "color" : picture !== "" && known && !missing ? "picture" : "wallpaper"
    readonly property color color: options.color
    readonly property string path: { // Of a still picture, "" for a color
        const background = Config.options.background;
        return kind === "picture" ? picture : kind === "color" ? "" : /\.(mp4|webm|mkv|avi|mov)$/i.test(background.wallpaperPath) ? background.thumbnailPath : background.wallpaperPath;
    }
    readonly property bool blurred: Config.options.lock.blur.enable && kind !== "color"
    readonly property real dim: kind === "color" ? 0 : Math.max(0, Math.min(80, options.dim)) / 100
    readonly property bool veiled: dim >= 0.3 // Then the text has the color of the theme, otherwise one that suits the picture

    property real pictureLight: -1 // How bright the picture is as a whole, 0…1. Only for the widgets
    readonly property bool lightWanted: kind === "picture" && Config.options.lock.widgets.items.length > 0
    readonly property string lightOf: lightWanted ? picture : ""
    onLightOfChanged: {
        pictureLight = -1;
        lighter.running = false;
        lighter.running = lightOf !== "";
    }
    Process {
        id: lighter
        command: ["magick", `${root.lightOf}[0]`, "-resize", "1x1!", "-format", "%[fx:u.r] %[fx:u.g] %[fx:u.b]", "info:"]
        stdout: StdioCollector { id: lightAnswer }
        onExited: code => {
            const [r, g, b] = lightAnswer.text.split(" ").map(Number);
            if (code === 0 && b >= 0) root.pictureLight = root.lightIn(Qt.rgba(r, g, b, 1));
        }
    }
    function linear(v: real): real { return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }
    function lightIn(c: color): real { return 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b); }
    /** How bright the lock screen is where the wallpaper has this luminance. -1: not known */
    function lightOver(wallpaper: real): real {
        if (kind === "color") return lightIn(color);
        const under = kind === "picture" ? pictureLight : wallpaper;
        if (under < 0) return -1;
        const seen = under <= 0.0031308 ? under * 12.92 : 1.055 * Math.pow(under, 1 / 2.4) - 0.055, veil = lightIn(Appearance.colors.colLayer0Base);
        return linear(seen * (1 - dim) + (veil <= 0.0031308 ? veil * 12.92 : 1.055 * Math.pow(veil, 1 / 2.4) - 0.055) * dim);
    }

    function measure(): void { // Also when the screen locks: the file could go away
        meter.running = false;
        if (picture === "") return;
        meter.path = picture;
        meter.running = true;
    }
    onPictureChanged: measure()
    Component.onCompleted: measure()
    Process {
        id: meter
        property string path
        command: ["magick", "identify", "-format", "%w %h", `${path}[0]`]
        stdout: StdioCollector { id: answer }
        onExited: code => {
            if (path !== root.picture) return;
            const [width, height] = answer.text.split(" ").map(Number);
            root.pictureSize = code === 0 && width > 0 && height > 0 ? Qt.size(width, height) : Qt.size(0, 0);
            root.measured = path;
        }
    }
}
