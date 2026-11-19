import qs.services
import qs.kit
import QtQuick

/** SMaterial with any transparency and blur. It takes its piece of the shared WallpaperBlur, or blurs its own piece when the blur is too weak for a small copy. */
Item {
    id: root
    property Item backdrop: null // null: solid
    property WallpaperBlur blur: null
    property real level: 88 // Of the blur, %
    property real transparency: 25 // %
    property real radius: 0
    readonly property bool solid: backdrop === null
    readonly property bool shared: blur !== null && blur.level === level && level >= DesktopWidgets.sharedBlur
    property rect area
    function locate(): void {
        if (!shared) return;
        const at = mapToItem(blur.backdrop, 0, 0), to = mapToItem(blur.backdrop, width, height); // A sample in the gallery is scaled
        const next = Qt.rect(at.x * blur.scaleX, at.y * blur.scaleY, (to.x - at.x) * blur.scaleX, (to.y - at.y) * blur.scaleY);
        if (Math.abs(next.x - area.x) + Math.abs(next.y - area.y) + Math.abs(next.width - area.width) + Math.abs(next.height - area.height) > 0.05) area = next;
    }
    onSharedChanged: locate()
    Component.onCompleted: locate()
    Connections { // Only when the window draws a frame anyway
        target: root.shared ? root.Window.window : null
        function onAfterAnimating(): void { root.locate(); }
    }
    ShaderEffectSource { id: piece; visible: false; width: root.area.width; height: root.area.height; sourceItem: root.shared ? root.blur.copy : null; sourceRect: root.area }
    Loader {
        id: own
        anchors.fill: parent
        active: !root.solid && !root.shared
        sourceComponent: SGlassBackdrop { backdrop: root.backdrop; blurRadius: root.level * 0.64; saturation: 0.5 }
    }
    ShaderEffect {
        anchors.fill: parent
        visible: !root.solid && (root.shared || own.item !== null)
        readonly property var under: root.shared ? piece : own.item
        readonly property size size: Qt.size(width, height)
        readonly property real radius: root.radius
        readonly property real bend: 0
        readonly property real rim: 0
        readonly property color tint: Qt.alpha(Theme.dark ? "#28282b" : "#f6f6f8", 1 - root.transparency / 100)
        fragmentShader: Qt.resolvedUrl("../../../../../shaders/glass.frag.qsb")
    }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.solid ? Theme.raisedBg : "transparent"
        border { width: 1; color: Theme.increaseContrast ? Theme.controlBorder : Theme.separator }
    }
}
