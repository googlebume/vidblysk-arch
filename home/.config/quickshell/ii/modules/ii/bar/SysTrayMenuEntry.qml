pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

RippleButton {
    id: root
    required property QsMenuEntry menuEntry
    property bool forceIconColumn: false
    property bool forceSpecialInteractionColumn: false
    readonly property bool hasIcon: menuEntry.icon.length > 0
    readonly property bool hasSpecialInteraction: menuEntry.buttonType !== QsMenuButtonType.None

    signal dismiss()
    signal openSubmenu(handle: QsMenuHandle)

    colBackground: menuEntry.isSeparator ? (Appearance.apple ? Appearance.colors.colSeparator : Appearance.m3colors.m3outlineVariant) : ColorUtils.transparentize(Appearance.colors.colLayer0)
    colBackgroundHover: Appearance.apple ? Appearance.colors.colPrimaryGlass : Appearance.colors.colLayer1Hover
    readonly property color colText: !Appearance.apple ? Appearance.colors.colOnLayer0 :
        !root.enabled ? ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.65) :
        root.hovered ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer0
    readonly property real glyphSize: Appearance.apple ? 16 : 20
    colRipple: Appearance.apple ? Appearance.colors.colPrimaryGlassActive : Appearance.colors.colLayer1Active
    enabled: !menuEntry.isSeparator && (menuEntry.enabled || !Appearance.apple)
    opacity: 1

    horizontalPadding: Appearance.apple ? 9 : 12
    implicitWidth: contentItem.implicitWidth + horizontalPadding * 2
    implicitHeight: menuEntry.isSeparator ? 1 : Appearance.apple ? 26 : 36
    readonly property int separatorMargin: !menuEntry.isSeparator ? 0 : Appearance.apple ? 5 : 4
    Layout.topMargin: separatorMargin
    Layout.bottomMargin: separatorMargin
    Layout.leftMargin: Appearance.apple && menuEntry.isSeparator ? horizontalPadding : 0
    Layout.rightMargin: Layout.leftMargin
    Layout.fillWidth: true

    Component.onCompleted: {
        if (menuEntry.isSeparator) {
            root.buttonColor = root.colBackground;
        }
    }

    releaseAction: () => { 
        if (menuEntry.hasChildren) {
            root.openSubmenu(root.menuEntry);
            return;
        }
        menuEntry.triggered();
        root.dismiss(); 
    }
    altAction: (event) => { // Not hog right-click
        event.accepted = false;
    }

    contentItem: RowLayout {
        id: contentItem
        anchors {
            verticalCenter: parent.verticalCenter
            left: parent.left
            right: parent.right
            leftMargin: root.horizontalPadding
            rightMargin: root.horizontalPadding
        }
        spacing: 8
        visible: !root.menuEntry.isSeparator

        // Interaction: checkbox or radio button
        Item {
            visible: root.hasSpecialInteraction || root.forceSpecialInteractionColumn
            implicitWidth: root.glyphSize
            implicitHeight: root.glyphSize

            Loader {
                anchors.fill: parent
                active: root.menuEntry.buttonType === QsMenuButtonType.RadioButton && !Appearance.apple

                sourceComponent: StyledRadioButton {
                    enabled: false
                    padding: 0
                    checked: root.menuEntry.checkState === Qt.Checked
                }
            }

            Loader {
                anchors.fill: parent
                active: (root.menuEntry.buttonType === QsMenuButtonType.CheckBox || (Appearance.apple && root.hasSpecialInteraction)) && root.menuEntry.checkState !== Qt.Unchecked

                sourceComponent: MaterialSymbol {
                    text: root.menuEntry.checkState === Qt.PartiallyChecked ? "check_indeterminate_small" : "check"
                    color: root.colText
                    iconSize: root.glyphSize
                }
            }
        }

        // Button icon
        Item {
            visible: root.hasIcon || root.forceIconColumn
            implicitWidth: root.glyphSize
            implicitHeight: root.glyphSize

            Loader {
                anchors.centerIn: parent
                active: root.menuEntry.icon.length > 0
                sourceComponent: IconImage {
                    asynchronous: false // Qt crashes when two threads read the icon theme
                    source: root.menuEntry.icon
                    implicitSize: root.glyphSize
                    mipmap: true
                }
            }
        }

        StyledText {
            id: label
            text: root.menuEntry.text
            color: root.colText
            font.pixelSize: Appearance.font.pixelSize.smallie
            Layout.fillWidth: true
        }

        Loader {
            active: root.menuEntry.hasChildren

            sourceComponent: MaterialSymbol {
                text: "chevron_right"
                color: root.colText
                iconSize: root.glyphSize
            }
        }
    }
}
