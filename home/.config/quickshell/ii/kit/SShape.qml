import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "SShapeMath.js" as M

/**
 * Shape: base of the figures and a figure of its own with `outline: (w, h, inset) => commands` of SShapeMath.
 * .fill, .stroke(style:), .strokeBorder, .inset(by:), .trim(from:to:), .rotation, .scale, .offset, shadows inside and outside.
 */
Item {
    id: root
    property var outline: (w, h, inset) => M.roundedRect(w, h, [0, 0, 0, 0], false)
    property color fill: strokeWidth > 0 ? "transparent" : Theme.accent
    property string level: "primary" // Hierarchical style: primary, secondary, tertiary, quaternary, quinary
    property SShapeGradient gradient: null
    property Item image: null // ImagePaint: an Image or an item with a layer
    property real imageScale: 1
    property bool eoFill: false // FillStyle(eoFill:)
    // StrokeStyle
    property color strokeColor: Theme.accent
    property SShapeGradient strokeGradient: null
    property real strokeWidth: 0
    property string lineCap: "butt" // butt, round, square
    property string lineJoin: "miter" // miter, round, bevel
    property real miterLimit: 10
    property var dash: [] // px
    property real dashPhase: 0
    property bool strokeBorder: false // The line stays inside of the shape
    property real inset: 0
    property real trimFrom: 0
    property real trimTo: 1
    // ScaledShape, RotatedShape, OffsetShape, TransformedShape: the path changes, the frame stays
    property real pathScale: 1
    property real pathRotation: 0
    property point pathOffset: Qt.point(0, 0)
    property var pathTransform: null // [a, b, c, d, tx, ty]
    // ShadowStyle
    property color shadowColor: Theme.shadow
    property real shadowRadius: 0
    property point shadowOffset: Qt.point(0, 2)
    property color innerShadowColor: Theme.shadow
    property real innerShadowRadius: 0
    property point innerShadowOffset: Qt.point(0, 2)

    readonly property real edge: inset + (strokeBorder ? strokeWidth / 2 : 0)
    readonly property var commands: {
        const w = Math.max(0, width - edge * 2), h = Math.max(0, height - edge * 2);
        let c = w > 0 && h > 0 ? outline(w, h, edge) : [];
        if (edge) c = M.transform(c, [1, 0, 0, 1, edge, edge]);
        if (pathScale !== 1) c = M.transform(c, [pathScale, 0, 0, pathScale, width / 2 * (1 - pathScale), height / 2 * (1 - pathScale)]);
        if (pathRotation) c = M.transform(c, M.rotation(pathRotation, width / 2, height / 2));
        if (pathOffset.x || pathOffset.y) c = M.transform(c, [1, 0, 0, 1, pathOffset.x, pathOffset.y]);
        if (pathTransform) c = M.transform(c, pathTransform);
        return trimFrom > 0 || trimTo < 1 ? M.trim(c, trimFrom, trimTo) : c;
    }
    readonly property string svg: M.toSvg(commands)
    readonly property real strength: ({ secondary: 0.5, tertiary: 0.25, quaternary: 0.18, quinary: 0.12 })[level] ?? 1
    function hits(point: point): bool { return M.inside(M.flatten(commands), point.x, point.y); } // Path.contains, also the area for the pointer
    containmentMask: QtObject { function contains(point: point): bool { return root.hits(point); } }
    implicitWidth: 80; implicitHeight: 80

    component Ramp: GradientStop {
        property int at
        property SShapeGradient from
        property bool back: false
        property real part: 1
        readonly property var s: from ? from.stop(at) : null
        readonly property real place: s ? Math.min(1, s.at + at * 1e-5) * part : 0 // Two stops in one place keep their order
        position: back ? 1 - place : place
        color: !s ? "transparent" : s.color
    }
    component Paint: QtObject {
        id: paint
        property SShapeGradient g
        readonly property real part: g ? Math.min(1, Math.max(0.001, Math.abs(g.endAngle - g.startAngle) / 360)) : 1
        readonly property var value: !g ? null : g.type === "linear" ? line : g.type === "angular" || g.type === "conic" ? turn : ball
        readonly property LinearGradient line: LinearGradient {
            x1: (paint.g?.startPoint.x ?? 0) * root.width; y1: (paint.g?.startPoint.y ?? 0) * root.height
            x2: (paint.g?.endPoint.x ?? 0) * root.width; y2: (paint.g?.endPoint.y ?? 1) * root.height
            Ramp { at: 0; from: paint.g } Ramp { at: 1; from: paint.g } Ramp { at: 2; from: paint.g } Ramp { at: 3; from: paint.g } Ramp { at: 4; from: paint.g } Ramp { at: 5; from: paint.g } Ramp { at: 6; from: paint.g } Ramp { at: 7; from: paint.g }
        }
        // An ellipse is a circle in the square of the width, squeezed by the transform of the fill
        readonly property bool oval: g?.type === "elliptical"
        readonly property RadialGradient ball: RadialGradient {
            centerX: (paint.g?.center.x ?? 0.5) * root.width; centerY: (paint.g?.center.y ?? 0.5) * (paint.oval ? root.width : root.height)
            focalX: centerX; focalY: centerY
            centerRadius: Math.max(0.01, (paint.g?.endRadius ?? 1) * (paint.oval ? root.width : 1)); focalRadius: Math.min(centerRadius, (paint.g?.startRadius ?? 0) * (paint.oval ? root.width : 1))
            Ramp { at: 0; from: paint.g } Ramp { at: 1; from: paint.g } Ramp { at: 2; from: paint.g } Ramp { at: 3; from: paint.g } Ramp { at: 4; from: paint.g } Ramp { at: 5; from: paint.g } Ramp { at: 6; from: paint.g } Ramp { at: 7; from: paint.g }
        }
        readonly property ConicalGradient turn: ConicalGradient { // Qt counts against the clock
            centerX: (paint.g?.center.x ?? 0.5) * root.width; centerY: (paint.g?.center.y ?? 0.5) * root.height; angle: -(paint.g?.startAngle ?? 0)
            Ramp { at: 7; from: paint.g; back: true; part: paint.part } Ramp { at: 6; from: paint.g; back: true; part: paint.part } Ramp { at: 5; from: paint.g; back: true; part: paint.part } Ramp { at: 4; from: paint.g; back: true; part: paint.part }
            Ramp { at: 3; from: paint.g; back: true; part: paint.part } Ramp { at: 2; from: paint.g; back: true; part: paint.part } Ramp { at: 1; from: paint.g; back: true; part: paint.part } Ramp { at: 0; from: paint.g; back: true; part: paint.part }
        }
        readonly property matrix4x4 matrix: oval && root.width > 0 ? Qt.matrix4x4(1, 0, 0, 0, 0, root.height / root.width, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) : Qt.matrix4x4()
    }
    Paint { id: inner; g: root.gradient }
    Paint { id: outer; g: root.strokeGradient }

    Shape {
        id: figure
        anchors.fill: parent
        opacity: root.strength
        preferredRendererType: Shape.CurveRenderer
        layer.enabled: root.shadowRadius > 0
        layer.effect: MultiEffect {
            shadowEnabled: true; shadowColor: root.shadowColor; shadowBlur: 1; blurMax: Math.max(2, root.shadowRadius * 2)
            shadowHorizontalOffset: root.shadowOffset.x; shadowVerticalOffset: root.shadowOffset.y
        }
        ShapePath {
            fillColor: inner.value || root.image ? "white" : root.fill
            fillGradient: inner.value
            fillItem: root.image
            fillTransform: root.image ? Qt.matrix4x4(root.imageScale, 0, 0, 0, 0, root.imageScale, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) : inner.matrix
            fillRule: root.eoFill ? ShapePath.OddEvenFill : ShapePath.WindingFill
            strokeColor: root.strokeWidth > 0 ? root.strokeColor : "transparent"
            strokeGradient: root.strokeWidth > 0 ? outer.value : null
            strokeWidth: root.strokeWidth > 0 ? root.strokeWidth : -1
            capStyle: root.lineCap === "round" ? ShapePath.RoundCap : root.lineCap === "square" ? ShapePath.SquareCap : ShapePath.FlatCap
            joinStyle: root.lineJoin === "round" ? ShapePath.RoundJoin : root.lineJoin === "bevel" ? ShapePath.BevelJoin : ShapePath.MiterJoin
            miterLimit: root.miterLimit
            strokeStyle: root.dash.length ? ShapePath.DashLine : ShapePath.SolidLine
            dashPattern: root.dash.length ? Array.from(root.dash).map(v => Math.max(0.001, v / Math.max(0.1, root.strokeWidth))) : [4, 2]
            dashOffset: root.dashPhase / Math.max(0.1, root.strokeWidth)
            PathSvg { path: root.svg }
        }
    }
    Loader { // Everything around the shape throws a shadow into it
        anchors.fill: parent
        active: root.innerShadowRadius > 0
        sourceComponent: Item {
            Item {
                id: around
                anchors.fill: parent
                visible: false
                layer.enabled: true
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: -1; fillColor: root.innerShadowColor; fillRule: ShapePath.OddEvenFill
                        PathSvg { path: `M-99 -99H${root.width + 99}V${root.height + 99}H-99Z` + M.toSvg(M.transform(root.commands, [1, 0, 0, 1, root.innerShadowOffset.x, root.innerShadowOffset.y])) }
                    }
                }
            }
            Item {
                id: hole
                anchors.fill: parent
                visible: false
                layer.enabled: true
                Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer; ShapePath { strokeWidth: -1; fillColor: "white"; PathSvg { path: root.svg } } }
            }
            MultiEffect {
                anchors.fill: parent
                source: around
                autoPaddingEnabled: false
                blurEnabled: true; blur: 1; blurMax: Math.max(2, root.innerShadowRadius * 2)
                maskEnabled: true; maskSource: hole; maskThresholdMin: 0.5; maskSpreadAtMin: 1
            }
        }
    }
}
