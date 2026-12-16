import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * A value on a scale: icon, name, slider, the value in words, an explanation below.
 * Follows `value`, reports only what the user does: edited() on every step, committed() when the knob is let go.
 */
ColumnLayout {
    id: root
    property string icon
    property string label
    property string note
    property real value
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property var format: v => `${Math.round(v)}%`
    signal edited(real newValue)
    signal committed(real newValue)
    Layout.fillWidth: true
    spacing: 0

    function snapped(v: real): real {
        return Number((Math.round(v / root.stepSize) * root.stepSize).toFixed(4));
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        Layout.minimumHeight: Appearance.sizes.controlHeight
        spacing: 10
        opacity: root.enabled ? 1 : 0.4

        OptionalMaterialSymbol {
            icon: root.icon
        }
        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: root.label
            color: Appearance.colors.colOnSecondaryContainer
        }
        StyledSlider {
            id: slider
            Layout.fillWidth: false
            Layout.preferredWidth: 220
            configuration: StyledSlider.Configuration.XS
            stopIndicatorValues: []
            from: root.from
            to: root.to
            stepSize: root.stepSize
            snapMode: Slider.SnapAlways
            tooltipContent: root.format(value)
            value: root.value
            Accessible.name: root.label
            property real sent
            onMoved: { // Only the user causes this, unlike valueChanged
                const next = root.snapped(value);
                if (next !== sent) root.edited(next);
                sent = next;
                if (!pressed) finish(); // Arrow keys and the wheel
            }
            onPressedChanged: if (pressed) sent = root.snapped(root.value); else finish()
            function finish() {
                const next = root.snapped(value);
                if (next !== root.snapped(root.value) || next === sent) root.committed(next);
                value = Qt.binding(() => root.value);
            }
        }
        StyledText {
            Layout.preferredWidth: 58
            horizontalAlignment: Text.AlignRight
            text: root.format(slider.pressed ? slider.value : root.value)
            color: Appearance.colors.colSubtext
        }
    }
    SettingsNote {
        Layout.leftMargin: root.icon ? 36 : 8
        text: root.note
    }
}
