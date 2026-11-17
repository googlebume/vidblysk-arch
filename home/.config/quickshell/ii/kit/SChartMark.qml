import QtQuick

/**
 * Base of the marks of SChart. Keys (`x: "month"`) name a field of a row, a function `(row, index) => value` works too.
 * Without `data` they are constants: `SRuleMark { y: 80 }`.
 */
QtObject {
    id: root
    property string type: "point"
    property var data: null
    property var x
    property var y
    property var xStart
    property var xEnd
    property var yStart
    property var yEnd
    property var angle // SectorMark
    property var key // Keeps a mark the same one while the data changes
    property var foregroundStyleBy: "" // Field with the name of the series
    property string series: "" // One name for all rows
    property color foregroundStyle: "transparent" // transparent: the color of the series
    property var colorValue: "" // Field with a number, for a heat map
    property string stacking: "standard" // MarkStackingMethod: standard, normalized, center, unstacked. grouped: .position(by:)
    property string interpolationMethod: "linear" // linear, monotone, catmullRom, cardinal, stepStart, stepCenter, stepEnd
    property real tension: 0
    property string symbol: "" // circle, square, triangle, diamond, pentagon, plus, cross, asterisk. by: one per series
    property real symbolSize: 8
    property var symbolSizeBy: ""
    property real lineWidth: 2
    property var dash: []
    property bool dashBySeries: false
    property bool gradientFill: false
    property real markOpacity: 1
    property real widthRatio: 0.66 // MarkDimension.ratio
    property real maxWidth: 28 // px, so that few bars do not become slabs
    property real cornerRadius: 4
    property real innerRadius: 0
    property real outerRadius: 1
    property real angularInset: 1
    property var annotation: null // (row) => text
    property string annotationPosition: "automatic" // top, bottom, leading, trailing, overlay
    property bool vectorized: false // PointPlot: thousands of marks in one picture
    property bool hidden: false
    property var plotted: null // LinePlot: (x) => y, AreaPlot: (x) => [y0, y1]
    property var domain
    property int samples: 160
    signal edited

    onDataChanged: edited()
    onXChanged: edited()
    onYChanged: edited()
    onXStartChanged: edited()
    onXEndChanged: edited()
    onYStartChanged: edited()
    onYEndChanged: edited()
    onForegroundStyleByChanged: edited()
    onForegroundStyleChanged: edited()
    onColorValueChanged: edited()
    onStackingChanged: edited()
    onInterpolationMethodChanged: edited()
    onTensionChanged: edited()
    onSymbolChanged: edited()
    onSymbolSizeChanged: edited()
    onLineWidthChanged: edited()
    onDashChanged: edited()
    onGradientFillChanged: edited()
    onMarkOpacityChanged: edited()
    onWidthRatioChanged: edited()
    onInnerRadiusChanged: edited()
    onOuterRadiusChanged: edited()
    onAngularInsetChanged: edited()
    onCornerRadiusChanged: edited()
    onAnnotationChanged: edited()
    onHiddenChanged: edited()
    onPlottedChanged: edited()
}
