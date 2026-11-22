import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets

/**
 * One of many values, in a pop-up menu. For up to about five short ones use SettingsChoice.
 */
ContentSubsection {
    id: root
    property var options: [] // [{ displayName, value, icon? }]
    property var currentValue
    property string placeholder: Translation.tr("Not selected")
    signal selected(var newValue)

    SettingsMenu {
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        choices: root.options
        current: root.options.findIndex(option => option.value === root.currentValue)
        placeholder: root.placeholder
        title: root.title
        onPicked: index => root.selected(root.options[index].value)
    }
}
