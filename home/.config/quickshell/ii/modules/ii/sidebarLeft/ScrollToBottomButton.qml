import qs.kit
import qs.services
import QtQuick

/** Over the end of a list, comes when the list is not at its end. */
Rectangle {
    id: root
    required property ListView target
    readonly property bool shown: target && !target.atYEnd && target.contentHeight > target.height
    anchors { bottom: parent.bottom; bottomMargin: 10; horizontalCenter: parent.horizontalCenter }
    width: button.width
    height: button.height
    radius: height / 2
    color: Theme.raisedBg // The text of the list must not show through
    opacity: shown ? 1 : 0
    visible: opacity > 0
    scale: shown || Theme.reduceMotion ? 1 : 0.7
    Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
    Behavior on scale { SSpring { response: 0.3; epsilon: 0.001 } }
    SButton {
        id: button
        borderShape: "capsule"
        icon: "arrow_downward"
        text: Translation.tr("Go to the end")
        onTriggered: root.target.positionViewAtEnd()
    }
}
