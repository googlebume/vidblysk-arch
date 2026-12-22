import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Controls

/**
 * Material 3 styled TextField (filled style)
 * https://m3.material.io/components/text-fields/overview
 * Note: We don't use NativeRendering because it makes the small placeholder text look weird
 */
TextField {
    id: root
    property bool showLabel: true // Apple mode: turn off when the row already has a label, the placeholder is then a prompt
    Material.theme: Material.System
    Material.accent: Appearance.m3colors.m3primary
    Material.primary: Appearance.m3colors.m3primary
    Material.background: Appearance.m3colors.m3surface
    Material.foreground: Appearance.m3colors.m3onSurface
    Material.containerStyle: Appearance.apple ? Material.Filled : Material.Outlined // The label has to be inside the Apple one
    background.visible: !Appearance.apple
    renderType: Text.QtRendering

    selectedTextColor: Appearance.m3colors.m3onSecondaryContainer
    selectionColor: Appearance.apple ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSecondaryContainer
    placeholderTextColor: Appearance.m3colors.m3outline
    clip: true

    font {
        family: Appearance.font.family.main
        pixelSize: Appearance?.font.pixelSize.small ?? 15
        hintingPreference: Font.PreferFullHinting
        variableAxes: Appearance.font.variableAxes.main
    }
    wrapMode: TextEdit.Wrap

    states: State { // Compact rounded field with the label outside
        when: Appearance.apple
        PropertyChanges {
            root.placeholderTextColor: "transparent" // See TextFieldLabel
            root.color: Qt.alpha(Appearance.colors.colOnSurface, root.enabled ? 1 : 0.4)
            root.implicitWidth: 200 // The label takes a share of the width, so it cannot depend on it
            root.topInset: labelLoader.item?.boxInset ?? 0
            root.bottomInset: root.topInset
            root.leftInset: labelLoader.item?.boxX ?? 0
            root.leftPadding: root.leftInset + 8
            root.rightPadding: 8
            root.topPadding: root.topInset + 5
            root.bottomPadding: root.topInset + 5
            root.implicitHeight: (labelLoader.item?.boxHeight ?? Appearance.sizes.controlHeight) + root.topInset * 2
        }
    }
    Loader {
        id: labelLoader
        active: Appearance.apple
        sourceComponent: TextFieldLabel {
            field: root
        }
    }

    Rectangle { // Apple mode background
        z: -1
        visible: Appearance.apple
        anchors.fill: parent
        anchors.leftMargin: root.leftInset
        anchors.topMargin: root.topInset
        anchors.bottomMargin: root.bottomInset
        radius: Appearance.rounding.verysmall
        color: Appearance.colors.colLayer2
        opacity: root.enabled ? 1 : 0.4
        border.width: root.activeFocus ? 2 : 1
        border.color: root.activeFocus ? Appearance.colors.colPrimary : Appearance.colors.colSeparator
        GlassRim {
            strength: Appearance.m3colors.darkmode ? 0.25 : 0.45
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        hoverEnabled: true
        cursorShape: Qt.IBeamCursor
    }
}
