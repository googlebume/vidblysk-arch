import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

RippleButton {
    id: button

    property string buttonIcon
    property string buttonText
    property bool keyboardDown: false
    property real size: Appearance.apple ? 84 : 120

    buttonRadius: (button.focus || button.down || Appearance.apple) ? size / 2 : Appearance.rounding.verylarge
    colBackground: button.keyboardDown ? Appearance.colors.colSecondaryContainerGlassActive : 
        (button.focus && !Appearance.apple) ? Appearance.colors.colPrimary : 
        Appearance.colors.colSecondaryContainerGlass
    colBackgroundHover: Appearance.apple ? Appearance.colors.colSecondaryContainerGlassHover : Appearance.colors.colPrimary
    colRipple: Appearance.apple ? Appearance.colors.colSecondaryContainerGlassActive : Appearance.colors.colPrimaryActive
    property color colText: Appearance.apple ? Appearance.colors.colOnSecondaryContainer : (button.down || button.keyboardDown || button.focus || button.hovered) ?
        Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer0

    Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
    background.implicitHeight: size
    background.implicitWidth: size

    Behavior on buttonRadius {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            keyboardDown = true
            button.clicked()
            event.accepted = true;
        }
    }
    Keys.onReleased: (event) => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            keyboardDown = false
            event.accepted = true;
        }
    }

    contentItem: MaterialSymbol {
        id: icon
        anchors.fill: parent
        color: button.colText
        horizontalAlignment: Text.AlignHCenter
        iconSize: button.size * (Appearance.apple ? 0.4 : 0.375)
        fill: Appearance.apple ? 1 : 0
        text: buttonIcon
    }

    StyledToolTip {
        text: buttonText
        extraVisibleCondition: !Appearance.apple // There's a label
    }

    Loader { // Focus ring and label
        active: Appearance.apple
        anchors.fill: parent
        sourceComponent: Item {
            Rectangle {
                anchors.fill: parent
                anchors.margins: -5
                visible: button.focus
                radius: height / 2
                color: "transparent"
                border.width: 3
                border.color: Appearance.colors.colPrimary
            }
            StyledText {
                anchors {
                    top: parent.bottom
                    topMargin: 10
                    horizontalCenter: parent.horizontalCenter
                }
                width: 116
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignTop
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                font.pixelSize: Appearance.font.pixelSize.smallie
                color: Appearance.colors.colOnLayer0
                text: button.buttonText
            }
        }
    }

}
