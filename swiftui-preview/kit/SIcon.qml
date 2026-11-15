import QtQuick

/**
 * A symbol. `name` is a Material Symbols ligature ("favorite"): SF Symbols may not be used outside of Apple platforms.
 * Without the font (Theme.symbolFont is empty) common symbols are plain characters, the rest a small square, never the word.
 */
Text {
    property string name
    property real size: 16
    property bool filled: false
    property int weight: 400
    readonly property bool plain: Theme.symbolFont === ""
    text: plain && name !== "" ? Theme.symbolChars[name] ?? "▢" : name
    width: plain ? size : undefined // Of the symbol, as with the font
    font.family: plain ? Theme.fontFamily : Theme.symbolFont
    font.pixelSize: size
    // Every combination of axes is a copy of the font in memory. The optical size goes in steps too small to see, like in the shell
    font.weight: Math.min(weight, 600) // Above 600 Qt makes it bold once more by itself
    font.hintingPreference: Font.PreferNoHinting
    font.variableAxes: plain ? ({}) : Object.assign({ FILL: filled ? 1 : 0, opsz: Math.max(20, Math.min(48, Math.round(size / 4) * 4)) }, weight > 600 ? { wght: weight } : {})
    color: Theme.label
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    textFormat: Text.PlainText
    renderType: size > 40 ? Text.CurveRendering : Text.NativeRendering // Curves take 90 KB for each symbol
    Accessible.ignored: true
}
