import qs.kit
import qs.modules.common
import QtQuick

/** A level of a dialog: name, value and a slider that shows `source`. */
Column {
    id: level
    property string title
    property string note
    property real from: 0
    property real source
    signal moved(real at)
    width: parent?.width ?? 0
    spacing: 2
    Item {
        width: parent.width
        height: name.height
        SText { id: name; width: parent.width - number.width - 8; text: level.title; elide: Text.ElideRight }
        SText { id: number; anchors.right: parent.right; text: level.note; level: "secondary"; font.features: ({ tnum: 1 }) }
    }
    SSlider {
        id: slider
        width: parent.width
        labelsHidden: true
        text: level.title
        surface: Theme.mix(Appearance.m3colors.m3surfaceContainerHigh, Theme.label, Theme.fill2.a)
        from: level.from
        value: level.source
        onEdited: at => level.moved(at)
        onEditingChanged: if (!editing) value = level.source // The protection against a sudden loud sound may have refused it
        valueText: at => `${Math.round(at * 100)}%`
        Connections { target: level; function onSourceChanged() { if (!slider.editing) slider.value = level.source; } }
    }
}
