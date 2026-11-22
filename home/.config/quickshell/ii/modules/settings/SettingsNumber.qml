import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

/**
 * A number with a stepper and an explanation under it. Follows `value`, reports only what differs from it.
 */
ColumnLayout {
    id: root
    property bool shown: true // Opens and closes smoothly, unlike `visible`
    readonly property Reveal reveal: Reveal { row: root; shown: root.shown }
    property string icon
    property string label
    property string note
    property int value
    property int from: 0
    property int to: 99
    property int stepSize: 1
    signal edited(int newValue)
    Layout.fillWidth: true
    spacing: 0

    RowLayout {
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        spacing: 10
        opacity: root.enabled ? 1 : Theme.disabledOpacity
        OptionalMaterialSymbol {
            icon: root.icon
        }
        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: root.label
            color: Appearance.colors.colOnSecondaryContainer
        }
        SStepper {
            hasField: true
            labelsHidden: true
            text: root.label // For a screen reader
            from: root.from
            to: root.to
            step: root.stepSize
            format: v => String(v) // Without separators: 1000, not 1 000
            parse: s => /^\s*-?\d+\s*$/.test(s) ? Number(s) : NaN
            value: root.value
            onEdited: newValue => {
                root.edited(newValue);
                value = Qt.binding(() => root.value);
            }
        }
    }
    SettingsNote {
        Layout.leftMargin: root.icon ? 36 : 8
        text: root.note
    }
}
