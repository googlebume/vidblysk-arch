import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

// In the Apple mode, SwiftUI's ContentUnavailableView
Item {
    id: root

    property bool shown: true
    property alias icon: shapeWidget.text
    property alias title: widgetNameText.text
    property alias description: widgetDescriptionText.text
    property alias shape: shapeWidget.shape
    property alias descriptionHorizontalAlignment: widgetDescriptionText.horizontalAlignment

    opacity: shown ? 1 : 0
    visible: opacity > 0
    anchors {
        fill: parent
        topMargin: Appearance.apple ? 0 : -30 * (1 - opacity)
        bottomMargin: Appearance.apple ? 0 : 30 * (1 - opacity)
    }

    Behavior on opacity {
        animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 5

        MaterialShapeWrappedMaterialSymbol {
            id: shapeWidget
            Layout.alignment: Qt.AlignHCenter
            padding: Appearance.apple ? 4 : 12
            iconSize: 56
            rotation: Appearance.apple ? 0 : -30 * (1 - root.opacity)
            color: Appearance.apple ? "transparent" : Appearance.colors.colSecondaryContainer
            colSymbol: Appearance.apple ? Appearance.colors.colSubtext : Appearance.colors.colOnSecondaryContainer
        }
        StyledText {
            id: widgetNameText
            visible: title !== ""
            Layout.alignment: Qt.AlignHCenter
            font {
                family: Appearance.font.family.title
                pixelSize: Appearance.font.pixelSize.larger
                variableAxes: Appearance.font.variableAxes.title
            }
            color: Appearance.apple ? Appearance.colors.colOnLayer0 : Appearance.m3colors.m3outline
            horizontalAlignment: Text.AlignHCenter
        }
        StyledText {
            id: widgetDescriptionText
            visible: description !== ""
            Layout.fillWidth: true
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.m3colors.m3outline
            horizontalAlignment: Appearance.apple ? Text.AlignHCenter : Text.AlignLeft
            wrapMode: Text.Wrap
        }
    }
}
