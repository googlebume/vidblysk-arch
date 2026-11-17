import QtQuick

/**
 * Vibrancy: text and symbols on a material take their color from what is behind it. `level` as in .foregroundStyle(.secondary).
 * Children give only the shape, their own colors are not used.
 */
Item {
    id: root
    property SMaterial surface: null
    property string level: "primary" // primary, secondary, tertiary, quaternary, separator, fill
    default property alias content: mask.data
    readonly property bool real: surface !== null && !surface.solid && visible
    readonly property real amount: ({ primary: 0.94, secondary: 0.62, tertiary: 0.4, quaternary: 0.24, fill: 0.2, separator: 0.16 })[level] ?? 0.94
    implicitWidth: mask.childrenRect.width
    implicitHeight: mask.childrenRect.height
    Item { id: mask; width: root.implicitWidth; height: root.implicitHeight; visible: false; layer.enabled: true; layer.smooth: true }
    ShaderEffect {
        width: mask.width; height: mask.height
        readonly property var shape: mask
        readonly property var under: root.real ? root.surface.blurred : mask
        readonly property real real: root.real ? 1 : 0
        readonly property real amount: root.amount
        readonly property real thickness: root.surface?.thickness ?? 1
        readonly property color ink: Theme.label
        readonly property color base: Theme.dark ? "#28282b" : "#f6f6f8"
        readonly property rect place: { // Where this item is on the material, 0…1
            let x = 0, y = 0, p = root;
            while (p && p !== root.surface && p !== root.surface?.parent) { x += p.x; y += p.y; p = p.parent; }
            if (root.surface && p === root.surface.parent) { x -= root.surface.x; y -= root.surface.y; }
            const w = Math.max(1, root.surface?.width ?? 1), h = Math.max(1, root.surface?.height ?? 1);
            return Qt.rect(x / w, y / h, width / w, height / h);
        }
        fragmentShader: Qt.resolvedUrl("../shaders/vibrancy.frag.qsb")
    }
}
