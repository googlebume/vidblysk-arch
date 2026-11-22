import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

/**
 * A switch whose state always comes from `value`, so it stays right when something else changes the setting. The whole row takes the click.
 */
SControl {
    id: root
    property string buttonIcon
    property string text
    property bool value
    property bool service: false // Green, see StyledSwitch.qml
    signal edited(bool newValue)

    Layout.fillWidth: true
    implicitHeight: Math.max(row.implicitHeight + 4, Appearance.sizes.controlHeight)
    liquid: false // A row of a form has no light of its own, only the switch reacts
    label: text
    role: Accessible.CheckBox
    Accessible.checkable: true
    Accessible.checked: value
    onClicked: edited(!value)
    opacity: enabled ? 1 : Theme.disabledOpacity // Also inside of a disabled SettingsOption, which stays bright: its note says why

    RowLayout {
        id: row
        anchors { left: parent.left; right: parent.right; margins: 8; verticalCenter: parent.verticalCenter }
        spacing: 10
        OptionalMaterialSymbol {
            icon: root.buttonIcon
        }
        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: root.text
            color: Appearance.colors.colOnSecondaryContainer
        }
        StyledSwitch { // Of the kit inside; a whole SToggle in every row would take half as much memory again
            focusPolicy: Qt.NoFocus // The row has it
            service: root.service
            down: root.down
            checked: root.value
            Accessible.ignored: true // The row says it
            onClicked: {
                root.edited(checked);
                checked = Qt.binding(() => root.value);
            }
            FocusRing {
                shown: root.focusVisible
                radius: height / 2
            }
        }
    }
}
