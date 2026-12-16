import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * A number with a stepper and an explanation under it. Follows `value`, reports only what differs from it.
 */
ColumnLayout {
    id: root
    property string icon
    property string label
    property string note
    property int value
    property alias from: box.from
    property alias to: box.to
    property alias stepSize: box.stepSize
    signal edited(int newValue)
    Layout.fillWidth: true
    spacing: 0

    ConfigSpinBox {
        id: box
        icon: root.icon
        text: root.label
        value: root.value
        onValueChanged: if (root.ready && !isNaN(value) && value !== root.value) root.edited(value)
    }
    property bool ready: false
    Component.onCompleted: { // `value` first gets clamped to the default range
        box.value = root.value;
        ready = true;
    }
    onValueChanged: if (ready && box.value !== value) box.value = value
    SettingsNote {
        Layout.leftMargin: root.icon ? 36 : 8
        text: root.note
    }
}
