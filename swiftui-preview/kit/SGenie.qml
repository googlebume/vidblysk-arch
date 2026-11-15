import QtQuick

/**
 * The genie: a window is poured into a tile of the dock and comes back the same way. Set `minimized`; it can be turned round at any
 * moment and keeps its speed. Lies over the scene that holds both items; the tile has to be below the window.
 *   SGenie { anchors.fill: parent; window: card; tile: dockTile; onLanded: … }
 */
Item {
    id: root
    property Item window: null
    property Item tile: null
    property bool minimized: false
    property real radius: window?.radius ?? 0
    property real duration: 0.55
    readonly property alias progress: flow.value
    readonly property bool moving: flow.running
    signal landed // In the tile
    signal restored
    onMinimizedChanged: { place(); flow.target = minimized ? 1 : 0; }
    property rect from
    property rect to
    function place(): void {
        if (!window || !tile) return;
        from = window.mapToItem(root, 0, 0, window.width, window.height);
        to = tile.mapToItem(root, 0, 0, tile.width, tile.height);
    }
    SSpringValue {
        id: flow
        target: 0
        response: root.duration; dampingFraction: 1; epsilon: 0.002
        onSettled: if (target === 1) root.landed(); else root.restored()
    }
    // The window itself only fades with reduced motion
    Binding { target: root.window; property: "opacity"; value: Theme.reduceMotion ? 1 - flow.value : flow.value > 0 ? 0 : 1; when: root.window !== null }
    Binding { target: root.window; property: "enabled"; value: !root.minimized; when: root.window !== null }
    Loader {
        anchors.fill: parent
        active: root.window !== null && !Theme.reduceMotion && flow.value > 0 && flow.value < 1
        sourceComponent: ShaderEffect {
            readonly property real progress: Math.max(0, Math.min(1, flow.value))
            readonly property real radius: root.radius
            readonly property vector4d from: Qt.vector4d(root.from.x, root.from.y, root.from.width, root.from.height)
            readonly property vector4d to: Qt.vector4d(root.to.x, root.to.y, root.to.width, root.to.height)
            readonly property Item source: ShaderEffectSource { sourceItem: root.window; live: true; mipmap: true; textureSize: Qt.size(Math.max(1, root.from.width * Screen.devicePixelRatio), Math.max(1, root.from.height * Screen.devicePixelRatio)) }
            mesh: GridMesh { resolution: Qt.size(12, 40) }
            vertexShader: Qt.resolvedUrl("../shaders/genieWindow.vert.qsb")
            fragmentShader: Qt.resolvedUrl("../shaders/genieWindow.frag.qsb")
        }
    }
}
