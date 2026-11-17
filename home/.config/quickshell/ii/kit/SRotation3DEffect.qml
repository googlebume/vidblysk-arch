import QtQuick

/**
 * .rotation3DEffect(angle, axis:, anchor:, perspective:) as a transform: `transform: SRotation3DEffect { target: card; angle: 40 }`.
 * Text stays smooth if the item has `layer.enabled: true; layer.smooth: true`.
 * `projection`: ProjectionTransform, nine numbers of a 3 x 3 matrix by rows, instead of the rotation.
 */
Matrix4x4 {
    id: root
    property Item target
    property real angle: 0
    property vector3d axis: Qt.vector3d(0, 1, 0)
    property point anchor: Qt.point(0.5, 0.5)
    property real perspective: 1
    property var projection: null
    matrix: {
        const w = target?.width ?? 0, h = target?.height ?? 0, ax = anchor.x * w, ay = anchor.y * h;
        const there = Qt.matrix4x4(1, 0, 0, ax, 0, 1, 0, ay, 0, 0, 1, 0, 0, 0, 0, 1), back = Qt.matrix4x4(1, 0, 0, -ax, 0, 1, 0, -ay, 0, 0, 1, 0, 0, 0, 0, 1);
        if (projection) { const p = projection; return there.times(Qt.matrix4x4(p[0], p[1], 0, p[2], p[3], p[4], 0, p[5], 0, 0, 1, 0, p[6], p[7], 0, p[8])).times(back); }
        const l = axis.length() || 1, x = axis.x / l, y = axis.y / l, z = axis.z / l, a = angle * Math.PI / 180, s = Math.sin(a), c = Math.cos(a), t = 1 - c;
        const k = -perspective / Math.max(1, w, h), zx = t * x * z - s * y, zy = t * y * z + s * x; // Depth is only used to divide, everything stays in one plane
        return there.times(Qt.matrix4x4(t * x * x + c, t * x * y - s * z, 0, 0, t * x * y + s * z, t * y * y + c, 0, 0, 0, 0, 1, 0, k * zx, k * zy, 0, 1)).times(back);
    }
}
