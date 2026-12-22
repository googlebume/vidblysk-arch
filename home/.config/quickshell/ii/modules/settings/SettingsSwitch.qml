import QtQuick
import qs.modules.common.widgets

/**
 * A switch whose state always comes from `value`, so it stays right when something else changes the setting.
 */
ConfigSwitch {
    id: root
    property bool value
    signal edited(bool newValue)
    checked: value
    onClicked: { // Runs after ConfigSwitch has flipped `checked`, which drops the binding
        root.edited(checked);
        checked = Qt.binding(() => root.value);
    }
}
