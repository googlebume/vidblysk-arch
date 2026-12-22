import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets

Item {
    id: root
    required property real value
    required property string icon
    required property string name
    property bool rotateIcon: false
    property bool scaleIcon: false
    property alias from: valueProgressBar.from
    property alias to: valueProgressBar.to

    property real valueIndicatorVerticalPadding: Appearance.apple ? 10 : 9
    property real valueIndicatorLeftPadding: Appearance.apple ? 12 : 10
    property real valueIndicatorRightPadding: 20 // An icon is circle ish, a column isn't, hence the extra padding

    implicitWidth: (Appearance.apple ? 260 : Appearance.sizes.osdWidth) + 2 * Appearance.sizes.elevationMargin
    implicitHeight: valueIndicator.implicitHeight + 2 * Appearance.sizes.elevationMargin

    StyledRectangularShadow {
        target: valueIndicator
    }
    Rectangle {
        id: valueIndicator
        anchors {
            fill: parent
            margins: Appearance.sizes.elevationMargin
        }
        radius: Appearance.apple ? Appearance.rounding.large : Appearance.rounding.full
        color: Appearance.colors.colLayer0
        border.width: Appearance.apple ? 1 : 0
        border.color: Appearance.colors.colLayer0Border

        GlassRim {}

        implicitWidth: valueRow.implicitWidth
        implicitHeight: valueRow.implicitHeight

        RowLayout { // Icon on the left, stuff on the right
            id: valueRow
            Layout.margins: 10
            anchors.fill: parent
            spacing: 10

            Item {
                implicitWidth: 30
                implicitHeight: 30
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: valueIndicatorLeftPadding
                Layout.topMargin: valueIndicatorVerticalPadding
                Layout.bottomMargin: valueIndicatorVerticalPadding

                MaterialSymbol { // Icon
                    anchors {
                        centerIn: parent
                        alignWhenCentered: !root.rotateIcon
                    }
                    color: Appearance.colors.colOnLayer0
                    renderType: Text.QtRendering

                    text: root.icon
                    iconSize: Appearance.apple ? 22 : 20 + 10 * (root.scaleIcon ? value : 1)
                    rotation: 180 * (root.rotateIcon ? value : 0)

                    Behavior on iconSize {
                        animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
                    }
                    Behavior on rotation {
                        animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
                    }
                
                }
            }
            ColumnLayout { // Stuff
                Layout.alignment: Qt.AlignVCenter
                Layout.rightMargin: Appearance.apple ? 18 : valueIndicatorRightPadding
                spacing: 5

                RowLayout { // Name fill left, value on the right end
                    Layout.leftMargin: Appearance.apple ? 0 : valueProgressBar.height / 2 // Align text with progressbar radius curve's left end
                    Layout.rightMargin: Appearance.apple ? 0 : valueProgressBar.height / 2 // Align text with progressbar radius curve's left end

                    StyledText {
                        color: Appearance.colors.colOnLayer0
                        font.pixelSize: Appearance.apple ? Appearance.font.pixelSize.smallie : Appearance.font.pixelSize.small
                        font.variableAxes: Appearance.apple ? Appearance.font.variableAxes.title : Appearance.font.variableAxes.main
                        Layout.fillWidth: true
                        text: root.name
                    }

                    StyledText {
                        color: Appearance.apple ? Appearance.colors.colSubtext : Appearance.colors.colOnLayer0
                        font.pixelSize: Appearance.apple ? Appearance.font.pixelSize.smallie : Appearance.font.pixelSize.small
                        Layout.fillWidth: false
                        text: Math.round(root.value * 100)
                    }
                }
                
                StyledProgressBar {
                    id: valueProgressBar
                    Layout.fillWidth: true
                    valueBarHeight: Appearance.apple ? 6 : 4
                    value: root.value
                }
            }
        }
    }
}
