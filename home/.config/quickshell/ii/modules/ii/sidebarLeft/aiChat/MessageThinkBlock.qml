pragma ComponentBehavior: Bound
import qs.kit
import qs.services
import QtQuick
import QtQuick.Layouts

/** What the model thought before the answer, folded. */
Rectangle {
    id: root
    readonly property string segmentType: "think"
    property bool editing: false
    property bool renderMarkdown: true
    property bool enableMouseSelection: false
    property var segmentContent: ({})
    property var messageData: {}
    property bool done: true
    property bool completed: false
    property bool collapsed: true

    Layout.fillWidth: true
    implicitHeight: 32 + (collapsed ? 0 : (words.item?.implicitHeight ?? 0) + 12)
    radius: Theme.radius.control
    color: Theme.fill2
    border { width: Theme.increaseContrast ? 1 : 0; color: Theme.controlBorder }
    clip: true
    Behavior on implicitHeight { enabled: root.completed; SSpring { response: 0.35; epsilon: 0.5 } }

    SControl {
        id: head
        width: parent.width
        height: 32
        enabled: root.completed
        label: title.text
        Accessible.expandable: true
        Accessible.expanded: !root.collapsed
        onClicked: root.collapsed = !root.collapsed
        plate: Rectangle {
            parent: head
            anchors.fill: parent
            radius: root.radius
            color: head.down ? Theme.fillPressed : head.hovered ? Theme.fill2 : Qt.alpha(Theme.fill2, 0)
            Behavior on color { enabled: !head.down; SFade {} }
            SFocusRing { shown: head.focusVisible; gap: -2 }
        }
        SIcon { x: 10; anchors.verticalCenter: parent.verticalCenter; name: "linked_services"; size: 16; color: Theme.label2 }
        SText { id: title; x: 34; anchors.verticalCenter: parent.verticalCenter; text: root.completed ? Translation.tr("Thought process") : Translation.tr("Thinking…") + "…" }
        SIcon {
            visible: root.completed
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            name: "keyboard_arrow_down"
            size: 16
            color: Theme.label2
            rotation: root.collapsed ? 0 : 180
            Behavior on rotation { SSpring { response: 0.35; epsilon: 0.5 } }
        }
    }
    Loader {
        id: words
        x: 10
        y: 34
        width: parent.width - 20
        active: !root.collapsed || root.implicitHeight > 33 || root.editing
        opacity: root.collapsed ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
        sourceComponent: MessageTextBlock {
            editing: root.editing
            renderMarkdown: root.renderMarkdown
            enableMouseSelection: root.enableMouseSelection
            messageData: root.messageData
            done: root.done
            segmentContent: root.segmentContent
            onEdited: text => root.segmentContent = text
        }
    }
}
