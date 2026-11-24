import QtQuick
import qs.kit

/** The bubble of SHelpTag */
Item {
    id: root
    required property string text
    property bool shown: false
    property real horizontalPadding: 7
    property real verticalPadding: 4
    property alias font: words.font
    implicitWidth: words.width + horizontalPadding * 2
    implicitHeight: words.height + verticalPadding * 2
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.duration(root.shown ? 90 : 140) } }

    SShadow {
        anchors.fill: parent
        radius: Theme.radius.small
        blur: 10
        offset.y: 3
        color: Theme.shadow
        opacity: 0.6
    }
    Rectangle {
        anchors.fill: parent
        radius: Math.min(Theme.radius.small, height / 2)
        color: Theme.raisedBg
        border.width: 1
        border.color: Theme.increaseContrast ? Theme.controlBorder : Theme.separator
    }
    SText {
        id: words
        anchors.centerIn: parent
        width: Math.min(Math.ceil(implicitWidth), 320)
        text: root.text
        style: "subheadline"
        wrapMode: Text.WordWrap
    }
}
