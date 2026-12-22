import QtQuick
import qs.modules.common.widgets

/**
 * One of a few values. Only reports a value that differs from the current one.
 */
ContentSubsection {
    id: root
    property alias options: array.options
    property alias currentValue: array.currentValue
    signal selected(var newValue)

    ConfigSelectionArray {
        id: array
        opacity: enabled ? 1 : 0.4
        onSelected: newValue => {
            if (newValue !== currentValue) root.selected(newValue);
        }
    }
}
