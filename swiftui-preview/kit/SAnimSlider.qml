import QtQuick

/** A caption with the value over a Slider, for the knobs of the pages about motion */
Column {
    id: root
    property string label
    property real value: 0
    property real from: 0
    property real to: 1
    property int digits: 2
    property string unit
    signal edited(real value)
    width: 190
    spacing: 4
    function format(v: real): string { return v.toFixed(digits).replace(".", ",").replace("-", "−") + unit; }
    Row {
        width: parent.width
        SText { text: root.label; style: "callout"; width: parent.width - amount.implicitWidth; elide: Text.ElideRight }
        SText { id: amount; text: root.format(root.value); style: "callout"; level: "secondary"; font.features: ({ tnum: 1 }) }
    }
    SSlider { id: slider; width: parent.width; from: root.from; to: root.to; text: root.label; labelsHidden: true; onEdited: v => root.edited(v) }
    Binding { target: slider; property: "value"; value: root.value }
}
