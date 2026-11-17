import QtQuick

/**
 * Image(systemName:) with .symbolVariant, .symbolRenderingMode, .imageScale and variableValue, over SIcon.
 * Material Symbols have no layers, so the enclosing shape is the second layer.
 */
Item {
    id: root
    property string name
    property var variants: [] // fill, slash, circle, square
    property string renderingMode: "monochrome" // monochrome, hierarchical, palette, multicolor
    property var styles: [Theme.accent] // .foregroundStyle(first, second)
    property string imageScale: "medium" // small, medium, large
    property real size: 24 // Point size of the text around
    property int weight: 400
    property real variableValue: -1 // 0..1, fills from the leading edge
    property color surface: Theme.groupedBg // Behind the slash
    property string label
    readonly property bool filled: variants.includes("fill")
    readonly property string frame: variants.includes("circle") ? "circle" : variants.includes("square") ? "square" : ""
    readonly property real real: size * (({ small: 0.78, large: 1.28 })[imageScale] ?? 1)
    readonly property color first: renderingMode === "multicolor" ? Theme.system(({ favorite: "red", sunny: "yellow", eco: "green", cloud: "cyan", warning: "yellow", mic: "orange", notifications: "red" })[name] ?? "blue") : styles[0]
    readonly property color second: renderingMode === "palette" ? styles[1] ?? styles[0] : renderingMode === "hierarchical" ? Qt.alpha(first, 0.25) : first
    readonly property color ink: frame !== "" && filled ? (renderingMode === "hierarchical" ? first : renderingMode === "palette" ? first : Theme.onColor(first)) : first
    width: Math.round(real * (frame ? 1.45 : 1.1)); height: width
    implicitWidth: width; implicitHeight: height
    Accessible.role: Accessible.Graphic
    Accessible.name: label
    Accessible.ignored: label === ""
    Rectangle {
        visible: root.frame !== ""
        anchors.fill: parent
        radius: root.frame === "circle" ? width / 2 : width * 0.24
        color: root.filled ? root.second : "transparent"
        border.width: root.filled ? 0 : Math.max(1, root.real * 0.075); border.color: root.second
    }
    SIcon { anchors.centerIn: parent; name: root.name; size: root.frame ? root.real * 0.86 : root.real; weight: root.weight; filled: root.filled || root.renderingMode === "multicolor"; color: root.variableValue >= 0 ? Qt.alpha(root.ink, 0.25) : root.ink }
    Item {
        visible: root.variableValue >= 0
        clip: true
        width: glyph.x + glyph.width * Math.max(0, Math.min(1, root.variableValue)); height: parent.height
        SIcon { id: glyph; x: (root.width - width) / 2; y: (root.height - height) / 2; name: root.name; size: root.frame ? root.real * 0.86 : root.real; weight: root.weight; filled: root.filled; color: root.ink }
    }
    Item { // Slash with a gap beside it
        visible: root.variants.includes("slash")
        anchors.centerIn: parent
        width: root.real; height: root.real
        rotation: -45
        readonly property real line: Math.max(1.5, root.real * 0.085)
        Rectangle { x: (parent.width - width) / 2 + parent.line; width: parent.line; height: parent.height * 1.1; y: -height * 0.045; color: root.frame && root.filled ? root.second : root.surface }
        Rectangle { x: (parent.width - width) / 2; width: parent.line; height: parent.height * 1.1; y: -height * 0.045; radius: width / 2; color: root.ink }
    }
}
