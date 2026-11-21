import qs.kit
import QtQuick

/** A row in the list of a dialog: icon, name, state, a mark at the end. `details` unfold below it. */
Item {
    id: root
    property string icon
    property string title
    property string status
    property color statusColor: Theme.label2
    property string mark // Icon at the end
    property color markColor: Theme.label2
    property bool working: false
    property bool selected: false
    property bool expandable: false
    property bool expanded: false
    property alias rowEnabled: head.enabled
    default property alias details: detailColumn.data
    signal clicked

    width: ListView.view?.width ?? 0
    implicitHeight: head.height + fold.height
    clip: fold.height > 0

    Rectangle { // Separator, aligned with the text
        x: 42
        width: parent.width - x
        height: 1
        color: Theme.separator
        visible: root.y > 0
    }
    SControl {
        id: head
        x: 4
        width: parent.width - x * 2
        height: Math.max(44, labels.implicitHeight + 14)
        opacity: 1
        label: root.status === "" ? root.title : `${root.title}. ${root.status}`
        Accessible.selectable: true
        Accessible.selected: root.selected
        Accessible.expandable: root.expandable
        Accessible.expanded: root.expanded
        onClicked: root.clicked()
        plate: Rectangle {
            parent: head
            property bool liquidApart: true // Rows lie side by side, they do not join
            anchors { fill: parent; topMargin: 3; bottomMargin: 2 }
            radius: Theme.concentric(Theme.radius.card, 4)
            color: head.down ? Theme.fillPressed : head.hovered ? Theme.fill2 : Qt.alpha(Theme.fill2, 0)
            Behavior on color { enabled: !head.down; SFade {} }
            SFocusRing { shown: head.focusVisible; gap: -3 }
        }
        SIcon { x: 10; anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: 20; color: root.selected ? Theme.accent : Theme.label }
        Column {
            id: labels
            x: 38
            width: end.x - x - 8
            anchors.verticalCenter: parent.verticalCenter
            SText { width: parent.width; text: root.title; elide: Text.ElideRight; emphasized: root.selected }
            SText { visible: text !== ""; width: parent.width; text: root.status; style: "subheadline"; color: root.statusColor; elide: Text.ElideRight }
        }
        Item {
            id: end
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            width: root.working || root.expandable || root.mark !== "" ? 20 : 0
            height: 20
            Loader { anchors.centerIn: parent; active: root.working; sourceComponent: SSpinner {} }
            SIcon {
                visible: !root.working
                anchors.centerIn: parent
                name: root.expandable ? "chevron_right" : root.mark
                size: 18
                color: root.markColor
                rotation: root.expandable && root.expanded ? 90 : 0
                Behavior on rotation { SSpring { response: 0.35; dampingFraction: 0.7 } }
            }
        }
    }
    Item {
        id: fold
        y: head.height
        width: parent.width
        height: root.expanded ? detailColumn.implicitHeight + 12 : 0
        visible: height > 0
        enabled: root.expanded
        Behavior on height { SSpring { response: 0.35; epsilon: 0.5 } }
        Column {
            id: detailColumn
            x: 14
            y: 2
            width: parent.width - x * 2
            spacing: 8
        }
    }
}
