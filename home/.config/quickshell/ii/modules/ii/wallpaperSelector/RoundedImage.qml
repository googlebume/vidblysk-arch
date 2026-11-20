import QtQuick
import QtQuick.Shapes

/** A picture with round corners. The path is painted with the texture of `source`, so a long grid needs no offscreen layers. */
Shape {
    id: root
    required property Image source // Keep it invisible, it only holds the texture
    property real radius: 0
    readonly property size natural: Qt.size(Math.max(1, source?.implicitWidth ?? 1), Math.max(1, source?.implicitHeight ?? 1))
    readonly property real cover: Math.max(width / natural.width, height / natural.height)
    visible: source?.status === Image.Ready
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: -1
        fillColor: "white"
        fillItem: root.source
        fillTransform: Qt.matrix4x4(root.cover, 0, 0, (root.width - root.natural.width * root.cover) / 2,
            0, root.cover, 0, (root.height - root.natural.height * root.cover) / 2, 0, 0, 1, 0, 0, 0, 0, 1)
        PathRectangle { width: root.width; height: root.height; radius: Math.min(root.radius, root.width / 2, root.height / 2) }
    }
}
