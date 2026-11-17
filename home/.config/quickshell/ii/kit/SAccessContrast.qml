import QtQuick

/** A pair of colors and its WCAG ratio. A failure has a sign and a word, not only a color. */
Rectangle {
    id: root
    property color ink
    property color surface
    property real required: 4.5 // 3 for large text and for borders of controls
    property string caption
    readonly property real ratio: contrast(ink, surface)
    readonly property bool passes: ratio >= required
    function contrast(a: color, b: color): real { // Transparent ink is mixed with the surface first
        const x = Theme.luminance(Theme.mix(b, Qt.alpha(a, 1), a.a)), y = Theme.luminance(b);
        return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
    }
    implicitWidth: row.implicitWidth + 16
    implicitHeight: row.implicitHeight + 10
    radius: Theme.radius.small
    color: surface
    border { width: 1; color: Theme.separator }
    Accessible.role: Accessible.StaticText
    Accessible.name: `${caption}: ${ratio.toFixed(2)}, ${passes ? Theme.tr("достатньо") : Theme.tr("мало, треба ") + required}`
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 5
        SText { text: root.caption || "Аа"; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
        SText { text: root.ratio.toFixed(1); color: Theme.onColor(root.surface); style: "callout"; font.features: ({ tnum: 1 }); weight: root.passes ? 400 : 700; anchors.verticalCenter: parent.verticalCenter }
        SIcon { name: root.passes ? "check" : "warning"; filled: !root.passes; size: Theme.textSize("body") + 1; color: Theme.onColor(root.surface); anchors.verticalCenter: parent.verticalCenter }
    }
}
