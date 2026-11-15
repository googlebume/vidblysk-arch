import QtQuick

/**
 * Text with .font(.body), .bold(), .foregroundStyle(.secondary).
 * Set `weight`, not `font.weight` or `font.bold`: from 700 on Qt thickens the bold glyphs of a variable font once more, and they smear.
 */
Text {
    property string style: "body" // Key of Theme.textStyles
    property bool emphasized: false
    property string level: "primary" // primary, secondary, tertiary, quaternary
    property int weight: emphasized ? spec[3] : spec[2]
    readonly property var spec: Theme.textStyles[style] ?? Theme.textStyles.body
    font.family: Theme.fontFamily
    font.pixelSize: Theme.textSize(style)
    font.weight: Theme.fontWeight(weight)
    font.variableAxes: Theme.fontAxes(weight)
    font.letterSpacing: spec[0] >= 20 ? -0.4 : 0
    color: ({ secondary: Theme.label2, tertiary: Theme.label3, quaternary: Theme.label4 })[level] ?? Theme.label
    linkColor: Theme.link
    renderType: Text.NativeRendering
    textFormat: Text.PlainText
}
