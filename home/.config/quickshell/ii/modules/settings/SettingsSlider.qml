import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

/**
 * A value on a scale: icon, name, slider, the value in words, an explanation below.
 * Follows `value`, reports only what the user does: edited() on every step, committed() when the knob is let go.
 * With `usual` there is a button that brings that value back. For another meaning of that button set `resettable`, `changed` and onReset.
 */
ColumnLayout {
    id: root
    property bool shown: true // Opens and closes smoothly, unlike `visible`
    readonly property Reveal reveal: Reveal { row: root; shown: root.shown }
    property string icon
    property string label
    property string note
    property real value
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property var usual: undefined
    property bool resettable: usual !== undefined
    property bool changed: Math.abs(value - (usual ?? value)) > 1e-6
    property string resetHint: Translation.tr("Restore the default value")
    property var format: v => `${Math.round(v)}%`
    property color tint: Theme.accent
    property real valueWidth: 58
    signal edited(real newValue)
    signal committed(real newValue)
    signal reset()
    Layout.fillWidth: true
    spacing: 0
    onReset: {
        if (usual === undefined) return;
        edited(usual);
        committed(usual);
    }

    function snapped(v: real): real {
        return Number((from + Math.round((v - from) / stepSize) * stepSize).toFixed(4));
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: root.resettable ? 4 : 8
        Layout.minimumHeight: Appearance.sizes.controlHeight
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
        StyledSlider { // Of the kit inside; SSlider keeps its liquid all the time and takes twice as much memory
            id: slider
            Layout.fillWidth: false
            Layout.preferredWidth: root.resettable ? 200 : 220
            configuration: StyledSlider.Configuration.XS
            from: root.from
            to: root.to
            stepSize: root.stepSize
            snapMode: Slider.SnapAlways
            highlightColor: root.tint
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
            function finish(): void {
                const next = root.snapped(value);
                if (next !== root.snapped(root.value) || next === sent) root.committed(next);
                value = Qt.binding(() => root.value);
            }
        }
        StyledText {
            Layout.preferredWidth: root.valueWidth
            horizontalAlignment: Text.AlignRight
            text: root.format(slider.pressed ? slider.value : root.value)
            color: Appearance.colors.colSubtext
        }
        Loader {
            active: root.resettable
            visible: active
            sourceComponent: SettingsReset {
                name: root.label
                hint: root.resetHint
                changed: root.changed
                onTriggered: root.reset()
            }
        }
    }
    SettingsNote {
        Layout.leftMargin: root.icon ? 36 : 8
        text: root.note
    }
}
