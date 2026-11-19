import QtQuick
import qs.services
import qs.kit

/** Bar at the bottom of a frozen screen: controls in a capsule of glass and a round button that closes. Comes from below the edge. */
Row {
    id: root
    property Item backdrop: null // The frozen screen, seen through the glass. Must not contain the bar
    default property alias content: holder.data
    signal dismiss()
    spacing: 8

    property bool arrived: false
    Component.onCompleted: arrived = true
    opacity: arrived ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
    transform: Translate {
        y: root.arrived || Theme.reduceMotion ? 0 : root.height + 16
        Behavior on y { SSpring { response: 0.4; dampingFraction: 0.8 } }
    }

    SGlass {
        id: bed
        readonly property real padding: 6
        implicitWidth: holder.implicitWidth + padding * 2
        implicitHeight: 56
        width: implicitWidth
        height: implicitHeight
        radius: height / 2
        backdrop: root.backdrop
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true } // A press between the controls does not start a selection
        Row {
            id: holder
            x: bed.padding
            height: parent.height
            spacing: 6
        }
    }
    SButton {
        anchors.verticalCenter: parent.verticalCenter
        implicitHeight: 48
        controlSize: "extraLarge"
        buttonStyle: "glass"
        borderShape: "circle"
        icon: "close"
        label: Translation.tr("Close")
        backdrop: root.backdrop
        onTriggered: root.dismiss()
        SHelpTag { text: Translation.tr("Close") }
    }
}
