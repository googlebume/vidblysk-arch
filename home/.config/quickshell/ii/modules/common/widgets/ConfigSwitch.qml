import qs.modules.common.widgets
import qs.modules.common
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

RippleButton {
    id: root
    property string buttonIcon
    property alias iconSize: iconWidget.iconSize
    property alias service: switchWidget.service // Green, see StyledSwitch.qml

    liquid: false
    Layout.fillWidth: true
    implicitHeight: Appearance.apple ? Math.max(contentItem.implicitHeight + 2 * 2, Appearance.sizes.controlHeight) : contentItem.implicitHeight + 8 * 2
    // Apple mode: a form row has no highlight of its own, only the switch reacts
    colBackgroundHover: Appearance.apple ? colBackground : Appearance.colors.colLayer1Hover
    colRipple: Appearance.apple ? colBackground : Appearance.colors.colLayer1Active
    verticalPadding: Appearance.apple ? 2 : padding
    font.pixelSize: Appearance.font.pixelSize.small
    font.family: Appearance.apple ? Appearance.font.family.main : Qt.application.font.family
    font.variableAxes: Appearance.apple ? Appearance.font.variableAxes.main : ({})
    
    onClicked: checked = !checked

    contentItem: RowLayout {
        spacing: 10
        OptionalMaterialSymbol {
            id: iconWidget
            icon: root.buttonIcon
            opacity: root.enabled || Appearance.apple ? 1 : 0.4
            iconSize: Appearance.font.pixelSize.larger
        }
        StyledText {
            id: labelWidget
            Layout.fillWidth: true
            wrapMode: Appearance.apple ? Text.WordWrap : Text.NoWrap
            text: root.text
            font: root.font
            color: Appearance.colors.colOnSecondaryContainer
            opacity: root.enabled || Appearance.apple ? 1 : 0.4
        }
        StyledSwitch {
            id: switchWidget
            down: root.down
            Layout.fillWidth: false
            checked: root.checked
            onClicked: root.clicked()
        }
    }
}

