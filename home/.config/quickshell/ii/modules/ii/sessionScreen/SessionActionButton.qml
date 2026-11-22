import QtQuick
import QtQuick.Layouts
import qs.kit

/** A round button of the session screen with its name below. Enter and Space work as in every SControl. */
SControl {
    id: root
    property string buttonIcon
    property string buttonText
    property real size: 84

    label: buttonText
    implicitWidth: size
    implicitHeight: size
    Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
    plate: Rectangle {
        parent: root
        anchors.fill: parent
        radius: height / 2
        color: root.down ? root.pressFill(Theme.fillPressed) : root.hovered ? Theme.fillHover : Theme.fill
        border.width: Theme.increaseContrast ? 1 : 0
        border.color: Theme.label2
        Behavior on color { enabled: !root.down; SFade {} }
        SFocusRing { shown: root.focusVisible; targetRadius: root.size / 2 }
    }
    SIcon {
        anchors.fill: parent
        name: root.buttonIcon
        filled: true
        size: root.size > 70 ? 34 : 24
    }
    SText {
        anchors {
            top: parent.bottom
            topMargin: 10
            horizontalCenter: parent.horizontalCenter
        }
        width: 116
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
        text: root.buttonText
    }
}
