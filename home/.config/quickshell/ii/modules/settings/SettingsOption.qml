import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets

/**
 * SettingsSwitch with an explanation under it
 */
ColumnLayout {
    id: root
    property bool shown: true // Opens and closes smoothly, unlike `visible`
    readonly property Reveal reveal: Reveal { row: root; shown: root.shown }
    property string icon
    property string label
    property string note
    property bool value
    property bool service: false // Green, see StyledSwitch.qml
    signal edited(bool newValue)
    Layout.fillWidth: true
    spacing: 0

    SettingsSwitch {
        buttonIcon: root.icon
        text: root.label
        value: root.value
        service: root.service
        onEdited: newValue => root.edited(newValue)
    }
    SettingsNote {
        Layout.leftMargin: 36
        text: root.note
    }
}
