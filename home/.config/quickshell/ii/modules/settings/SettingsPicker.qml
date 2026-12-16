import QtQuick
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

    StyledComboBox {
        id: box
        opacity: enabled ? 1 : 0.4
        textRole: "displayName"
        model: root.options
        currentIndex: root.options.findIndex(option => option.value === root.currentValue)
        displayText: currentIndex >= 0 ? currentText : root.placeholder
        Accessible.name: root.title
        onActivated: index => {
            const value = root.options[index].value;
            currentIndex = Qt.binding(() => root.options.findIndex(option => option.value === root.currentValue));
            if (value !== root.currentValue) root.selected(value);
        }
    }
}
