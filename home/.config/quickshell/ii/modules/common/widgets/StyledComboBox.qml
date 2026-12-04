pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

ComboBox {
    id: root

    property string buttonIcon: ""
    property real buttonRadius: height / 2
    property color colBackground: Appearance.apple ? Appearance.colors.colFill : Appearance.colors.colSecondaryContainer
    property color colBackgroundHover: Appearance.apple ? Appearance.colors.colFillHover : Appearance.colors.colSecondaryContainerHover
    property color colBackgroundActive: Appearance.apple ? Appearance.colors.colFillActive : Appearance.colors.colSecondaryContainerActive

    onPressedChanged: pressed ? Liquid.press(root, root.width / 2, root.height / 2) : Liquid.release(root)

    implicitHeight: Appearance.apple ? Appearance.sizes.controlHeight : 40
    Layout.fillWidth: true
    opacity: (Appearance.apple && !root.enabled && (root.parent?.enabled ?? true)) ? 0.4 : 1

    background: Rectangle {
        radius: root.buttonRadius
        color: (Appearance.apple ? root.pressed : (root.down && !root.popup.visible)) ? root.colBackgroundActive : root.hovered ? root.colBackgroundHover : root.colBackground

        GlassRim {
            strength: Appearance.m3colors.darkmode ? 0.25 : 0.45
        }
        FocusRing {
            shown: root.visualFocus
        }

        Behavior on color {
            // Reading targetValue makes this update right before the write, so a press shows at once and eases out
            enabled: targetValue === undefined || !(Appearance.apple && root.pressed)
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            cursorShape: Qt.PointingHandCursor
        }
    }

    indicator: MaterialSymbol {
        x: root.width - width - (Appearance.apple ? 8 : 16)
        y: root.height / 2 - height / 2
        text: Appearance.apple ? "unfold_more" : "keyboard_arrow_down"
        iconSize: Appearance.font.pixelSize.larger
        color: Appearance.colors.colOnSecondaryContainer

        rotation: (root.popup.visible && !Appearance.apple) ? 180 : 0
        Behavior on rotation {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
    }

    contentItem: Item {
        implicitWidth: buttonLayout.implicitWidth
        implicitHeight: buttonLayout.implicitHeight

        RowLayout {
            id: buttonLayout
            anchors.fill: parent
            spacing: 8
            anchors.leftMargin: Appearance.apple ? 12 : 16
            anchors.rightMargin: 16

            Loader {
                Layout.alignment: Qt.AlignVCenter
                active: root.buttonIcon.length > 0 || (root.currentIndex >= 0 && typeof root.model[root.currentIndex] === 'object' && !!root.model[root.currentIndex]?.icon)
                visible: active
                sourceComponent: MaterialSymbol {
                    text: {
                        if (root.currentIndex >= 0 && typeof root.model[root.currentIndex] === 'object' && root.model[root.currentIndex]?.icon) {
                            return root.model[root.currentIndex].icon;
                        }
                        return root.buttonIcon;
                    }
                    iconSize: Appearance.font.pixelSize.larger
                    color: Appearance.colors.colOnSecondaryContainer
                }
            }

            StyledText {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                color: Appearance.colors.colOnSecondaryContainer
                text: root.displayText
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }
        }
    }

    delegate: ItemDelegate {
        id: itemDelegate
        width: ListView.view ? ListView.view.width : root.width
        implicitHeight: Appearance.apple ? Appearance.sizes.controlHeight : 40
        // The mouse and the arrow keys move the same highlight
        readonly property bool appleHighlight: Appearance.apple && root.highlightedIndex === index
        Binding { // The style's padding is too much for the shorter rows
            when: Appearance.apple
            itemDelegate.verticalPadding: 0
        }

        required property var model
        required property int index
        property color color: {
            if (Appearance.apple) return itemDelegate.appleHighlight ? Appearance.colors.colPrimaryGlass : ColorUtils.transparentize(Appearance.colors.colPrimaryGlass);
            if (root.currentIndex === itemDelegate.index) {
                if (itemDelegate.down) return Appearance.colors.colSecondaryContainerActive;
                if (itemDelegate.hovered) return Appearance.colors.colSecondaryContainerHover;
                return Appearance.colors.colSecondaryContainer;
            } else {
                if (itemDelegate.down) return Appearance.colors.colLayer3Active;
                if (itemDelegate.hovered) return Appearance.colors.colLayer3Hover;
                return ColorUtils.transparentize(Appearance.colors.colLayer3);
            }
        }
        property color colText: itemDelegate.appleHighlight ? Appearance.colors.colOnPrimary : (Appearance.apple || root.currentIndex === itemDelegate.index) ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer3

        background: Rectangle {
            anchors.fill: parent
            radius: Appearance.apple ? Appearance.rounding.normal - root.popup.padding : Appearance.rounding.small
            color: itemDelegate.color

            Behavior on color {
                enabled: !Appearance.apple
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                cursorShape: Qt.PointingHandCursor
            }
        }

        contentItem: RowLayout {
            spacing: 8
            anchors.leftMargin: 12
            anchors.rightMargin: 12

            Loader { // Checkmark. Always takes up room so that the names line up
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: Appearance.font.pixelSize.larger
                active: Appearance.apple
                visible: active
                sourceComponent: MaterialSymbol {
                    text: "check"
                    visible: root.currentIndex === itemDelegate.index
                    iconSize: Appearance.font.pixelSize.larger
                    color: itemDelegate.colText
                }
            }

            Loader {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredHeight: Appearance.font.pixelSize.larger
                active: typeof itemDelegate.model === 'object' && itemDelegate.model?.icon?.length > 0
                visible: active

                sourceComponent: Item {
                    implicitWidth: icon.implicitWidth
                    implicitHeight: Appearance.font.pixelSize.larger

                    MaterialSymbol {
                        id: icon
                        anchors.centerIn: parent
                        text: itemDelegate.model?.icon ?? ""
                        iconSize: Appearance.font.pixelSize.larger
                        color: itemDelegate.colText
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                Layout.preferredHeight: Appearance.font.pixelSize.larger
                color: itemDelegate.colText
                text: itemDelegate.model[root.textRole]
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }
        }
    }

    popup: Popup {
        y: root.height + 4
        width: root.width
        height: Math.min(listView.contentHeight + topPadding + bottomPadding, 300)
        padding: Appearance.apple ? 5 : 8
        margins: Appearance.apple ? 8 : -1 // Stays inside the window

        enter: Transition {
            PropertyAnimation {
                properties: "opacity"
                to: 1
                duration: Appearance.animation.elementMoveFast.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
            }
        }

        exit: Transition {
            PropertyAnimation {
                properties: "opacity"
                to: 0
                duration: Appearance.animation.elementMoveFast.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
            }
        }

        background: Item {
            StyledRectangularShadow {
                target: popupBackground
            }

            Rectangle {
                id: popupBackground
                anchors.fill: parent
                radius: Appearance.rounding.normal
                color: Appearance.m3colors.m3surfaceContainerHigh
                border.width: Appearance.apple ? 1 : 0
                border.color: Appearance.colors.colLayer0Border
            }
        }

        contentItem: StyledListView {
            id: listView
            clip: true
            implicitHeight: contentHeight
            spacing: 2
            model: root.popup.visible ? root.delegateModel : null
            currentIndex: root.highlightedIndex
        }
    }
}
