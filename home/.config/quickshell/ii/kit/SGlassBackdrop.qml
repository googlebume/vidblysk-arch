import QtQuick
import QtQuick.Effects

/**
 * What lies under a translucent surface as a texture for a shader: `ShaderEffect { property var under: thisItem }` is blurred,
 * `thisItem.sharp` is not. Follows the surface when it moves or is scaled. Not visible itself.
 */
Item {
    id: root
    property Item backdrop: null
    property real blurRadius: 28
    property real saturation: 0.25
    property real brightness: 0
    property bool live: true
    property bool wanted: true // false: draws nothing and costs nothing
    readonly property bool active: backdrop !== null && wanted && width > 1 && height > 1
    readonly property alias sharp: picture
    property rect area
    function locate(): void {
        if (!backdrop) return;
        const a = root.mapToItem(backdrop, 0, 0), b = root.mapToItem(backdrop, root.width, root.height);
        if (Math.abs(a.x - area.x) + Math.abs(a.y - area.y) + Math.abs(b.x - area.right) + Math.abs(b.y - area.bottom) > 0.2) area = Qt.rect(a.x, a.y, b.x - a.x, b.y - a.y);
    }
    onActiveChanged: locate()
    Connections { // Only when the window draws a frame anyway: a FrameAnimation would keep it drawing forever
        target: root.active && root.live ? root.Window.window : null
        function onAfterAnimating(): void { root.locate(); }
    }
    visible: false // The layer is still drawn for the shader
    layer.enabled: true // Always: a shader that has met the item without its layer stays black
    clip: true
    MultiEffect {
        anchors.fill: parent
        source: ShaderEffectSource { id: picture; sourceItem: root.active ? root.backdrop : null; sourceRect: root.area; live: root.live }
        autoPaddingEnabled: false
        blurEnabled: root.blurRadius > 0
        blurMax: 64
        blur: Math.min(1, root.blurRadius / 64)
        saturation: root.saturation
        brightness: root.brightness
    }
}
