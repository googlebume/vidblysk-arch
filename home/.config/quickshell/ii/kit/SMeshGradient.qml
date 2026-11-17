import QtQuick

/** MeshGradient(width:height:points:colors:smoothsColors:), 2 to 4 points a side. Points may be moved and animated. */
Item {
    id: root
    property int meshWidth: 3
    property int meshHeight: 3
    property var points: Array.from({ length: meshWidth * meshHeight }, (_, i) => Qt.point(i % meshWidth / (meshWidth - 1), Math.floor(i / meshWidth) / (meshHeight - 1)))
    property var colors: []
    property bool smoothsColors: true
    property real radius: 0
    readonly property bool valid: points.length >= meshWidth * meshHeight && colors.length >= meshWidth * meshHeight && meshWidth > 1 && meshHeight > 1 && meshWidth < 5 && meshHeight < 5
    function pack(f: var): matrix4x4 {
        const v = Array.from({ length: 16 }, (_, i) => { const r = Math.floor(i / 4), c = i % 4; return r < meshHeight && c < meshWidth ? f(r * meshWidth + c) : 0; });
        return Qt.matrix4x4(...v);
    }
    readonly property var tones: colors.map(c => Qt.color(String(c)))
    ShaderEffect {
        anchors.fill: parent
        visible: root.valid
        mesh: GridMesh { resolution: Qt.size(40, 40) }
        readonly property real columns: root.meshWidth
        readonly property real rows: root.meshHeight
        readonly property real smoothColors: root.smoothsColors ? 1 : 0
        readonly property real radius: root.radius
        readonly property size size: Qt.size(width, height)
        readonly property matrix4x4 px: root.valid ? root.pack(i => root.points[i].x) : Qt.matrix4x4()
        readonly property matrix4x4 py: root.valid ? root.pack(i => root.points[i].y) : Qt.matrix4x4()
        readonly property matrix4x4 red: root.valid ? root.pack(i => root.tones[i].r) : Qt.matrix4x4()
        readonly property matrix4x4 green: root.valid ? root.pack(i => root.tones[i].g) : Qt.matrix4x4()
        readonly property matrix4x4 blue: root.valid ? root.pack(i => root.tones[i].b) : Qt.matrix4x4()
        vertexShader: Qt.resolvedUrl("../shaders/meshGradient.vert.qsb")
        fragmentShader: Qt.resolvedUrl("../shaders/meshGradient.frag.qsb")
    }
}
