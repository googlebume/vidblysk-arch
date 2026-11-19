import qs.kit
import QtQuick
import Quickshell

/**
 * What is inside of a widget without a background, readable on the wallpaper. Theme.label and all made from it is for a plate, so where the
 * wallpaper under the widget asks for the other ink, light and dark change places here, for any content. Draws only with the window.
 */
Item {
    id: root
    required property Item content // Hidden, drawn here instead. It still takes the pointer
    property Item picture: null // Inside of it, stays as it is
    property var vivid: [] // WidgetVivid of it, they keep their colors
    readonly property real pad: 6 // Room for the soft edge
    readonly property bool dark: tone.luminance < 0 ? !Theme.dark : tone.luminance >= 0.18 // There black and white are read equally well
    WallpaperTone { id: tone; anchors.fill: parent }
    ShaderEffectSource {
        id: copy
        visible: false
        sourceItem: root.content
        hideSource: true
        sourceRect: Qt.rect(-root.content.x - root.pad, -root.content.y - root.pad, root.width + root.pad * 2, root.height + root.pad * 2)
    }
    Item { // Where they are
        id: places
        visible: false
        width: root.width + root.pad * 2
        height: root.height + root.pad * 2
        Repeater {
            model: root.vivid.length
            Rectangle {
                required property int index
                readonly property Item of: root.vivid[index] ?? null
                visible: of !== null && of.visible && of.width > 0
                radius: (of?.radius ?? 0) + 1
                color: (of?.band ?? 0) > 0 ? "transparent" : "white"
                border { width: (of?.band ?? 0) > 0 ? of.band + 2 : 0; color: "white" }
                function locate(): void {
                    if (!of) return;
                    const at = of.mapToItem(root, 0, 0), to = of.mapToItem(root, of.width, of.height);
                    x = at.x + root.pad - 1;
                    y = at.y + root.pad - 1;
                    width = to.x - at.x + 2;
                    height = to.y - at.y + 2;
                }
                onOfChanged: locate()
                Component.onCompleted: locate()
                Connections { target: root.Window.window; function onAfterAnimating(): void { locate(); } } // Only when the window draws a frame anyway
            }
        }
    }
    ShaderEffectSource { id: mask; visible: false; sourceItem: root.vivid.length ? places : null; textureSize: root.vivid.length ? Qt.size(0, 0) : Qt.size(1, 1) }
    ShaderEffect {
        anchors.fill: parent
        anchors.margins: -root.pad
        opacity: root.content.opacity // The copy is without it
        readonly property var ink: copy
        readonly property var same: mask
        readonly property real some: root.vivid.length ? 1 : 0
        property real flip: root.dark === Theme.dark ? 1 : 0
        Behavior on flip { NumberAnimation { duration: Theme.duration(200) } }
        readonly property real edge: 0.5
        readonly property real dark: root.dark ? 1 : 0
        readonly property size size: Qt.size(width, height)
        readonly property vector4d keep: {
            const it = root.picture;
            if (!it || !it.visible) return Qt.vector4d(0, 0, 0, 0);
            root.width; root.height; it.x; it.y; it.width; it.height;
            const at = it.mapToItem(root, 0, 0);
            return Qt.vector4d(at.x + root.pad, at.y + root.pad, at.x + it.width + root.pad, at.y + it.height + root.pad);
        }
        fragmentShader: Quickshell.shellPath("assets/shaders/widgetInk.frag.qsb")
    }
}
