import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Controls
import QtQuick.Layouts

/**
 * Material 3 styled TextArea (filled style)
 * https://m3.material.io/components/text-fields/overview
 * Note: We don't use NativeRendering because it makes the small placeholder text look weird
 */
TextArea {
    id: root
    property bool showLabel: true // Apple mode: turn off when the row already has a label, the placeholder is then a prompt
    Material.theme: Material.System
    Material.accent: Appearance.m3colors.m3primary
    Material.primary: Appearance.m3colors.m3primary
    Material.background: Appearance.m3colors.m3surface
    Material.foreground: Appearance.m3colors.m3onSurface
    Material.containerStyle: Material.Filled
    renderType: Text.QtRendering
    // In line with the other rows of a form
    Layout.leftMargin: Appearance.apple ? 8 : 0
    Layout.rightMargin: Appearance.apple ? 8 : 0

    selectedTextColor: Appearance.m3colors.m3onSecondaryContainer
    selectionColor: Appearance.apple ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSecondaryContainer
    placeholderTextColor: Appearance.m3colors.m3outline

    background: Rectangle {
        implicitHeight: Appearance.apple ? Appearance.sizes.controlHeight : 56
        color: Appearance.apple ? Appearance.colors.colLayer2 : Appearance.m3colors.m3surface
        topLeftRadius: Appearance.apple ? Appearance.rounding.verysmall : 4
        topRightRadius: topLeftRadius
        bottomLeftRadius: Appearance.apple ? Appearance.rounding.verysmall : 0
        bottomRightRadius: bottomLeftRadius
        border.width: !Appearance.apple ? 0 : root.activeFocus ? 2 : 1
        border.color: root.activeFocus ? Appearance.colors.colPrimary : Appearance.colors.colSeparator
        GlassRim {
            radius: parent.topLeftRadius
            strength: Appearance.m3colors.darkmode ? 0.25 : 0.45
        }
        Rectangle {
            visible: !Appearance.apple
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            height: 1
            color: root.focus ? Appearance.m3colors.m3primary : 
                root.hovered ? Appearance.m3colors.m3outline : Appearance.m3colors.m3outlineVariant

            Behavior on color {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }
        }
    }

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
            column: true
        }
    }
}
