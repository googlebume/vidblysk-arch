import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

GroupButton {
    id: root
    horizontalPadding: 12
    verticalPadding: Appearance.apple ? 4 : 8
    baseWidth: Appearance.apple ? Math.ceil(contentItem.implicitWidth) + horizontalPadding * 2 : contentItem.implicitWidth + horizontalPadding * 2 // Whole pixels: no seams in the track
    baseHeight: Appearance.apple ? Appearance.sizes.controlHeight : contentItem.implicitHeight + verticalPadding * 2
    bounce: false
    property string buttonIcon
    property bool leftmost: false
    property bool rightmost: false
    property bool flowing: false // The parent draws the track and the selected segment
    // Apple mode: a segment sits inside a track that joins with the ones of its neighbors
    readonly property real segmentInset: Appearance.apple ? 2 : 0
    topInset: segmentInset
    bottomInset: segmentInset
    leftInset: segmentInset
    rightInset: segmentInset
    leftRadius: (toggled || leftmost || Appearance.apple) ? (height / 2) : Appearance.rounding.unsharpenmore
    rightRadius: (toggled || rightmost || Appearance.apple) ? (height / 2) : Appearance.rounding.unsharpenmore
    colBackground: Appearance.apple ? ColorUtils.applyAlpha(Appearance.colors.colOnSurface, 0) : Appearance.colors.colSecondaryContainer
    colBackgroundHover: Appearance.apple ? Appearance.colors.colFill : Appearance.colors.colSecondaryContainerHover
    colBackgroundActive: Appearance.apple ? Appearance.colors.colFillActive : Appearance.colors.colSecondaryContainerActive
    colBackgroundToggled: flowing ? "transparent" : Appearance.apple ? Appearance.colors.colSegment : Appearance.colors.colPrimary
    colBackgroundToggledHover: flowing ? "transparent" : Appearance.apple ? Appearance.colors.colSegment : Appearance.colors.colPrimaryHover
    colBackgroundToggledActive: flowing ? "transparent" : Appearance.apple ? ColorUtils.mix(Appearance.colors.colSegment, Appearance.colors.colOnSurface, 0.9) : Appearance.colors.colPrimaryActive
    raised: toggled && !flowing
    liquid: !flowing
    readonly property color colContent: (toggled && !Appearance.apple) ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSecondaryContainer

    Loader {
        active: Appearance.apple && !root.flowing
        z: -2
        sourceComponent: Rectangle {
            width: root.width + (root.rightmost ? 0 : (root.parent?.spacing ?? 0))
            height: root.height
            color: Appearance.colors.colFill
            topLeftRadius: root.leftmost ? height / 2 : 0
            bottomLeftRadius: topLeftRadius
            topRightRadius: root.rightmost ? height / 2 : 0
            bottomRightRadius: topRightRadius
        }
    }

    contentItem: RowLayout {
        spacing: 4 * (root.buttonText?.length > 0)

        Loader {
            Layout.alignment: Qt.AlignVCenter
            active: root.buttonIcon && root.buttonIcon.length > 0
            visible: active
            sourceComponent: Item {
                implicitWidth: materialSymbol.implicitWidth
                MaterialSymbol {
                    id: materialSymbol
                    anchors.centerIn: parent
                    text: root.buttonIcon
                    iconSize: Appearance.font.pixelSize.larger
                    color: root.colContent
                }
            }
        }

        Item {
            implicitWidth: root.buttonText?.length > 0 ? textItem.implicitWidth : 0
            implicitHeight: textMetrics.height // Force height to that of regular text

            TextMetrics {
                id: textMetrics
                font.family: Appearance.font.family.main
                text: "Abc"
            }

            StyledText {
                id: textItem
                anchors.centerIn: parent
                color: root.colContent
                text: root.buttonText
            }
        }
    }
}
