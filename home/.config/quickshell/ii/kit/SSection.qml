import QtQuick
import "SFieldTools.js" as Tools

/** Section(header) { rows } footer:. With isCollapsible the header becomes a disclosure (Section(isExpanded:)) */
Column {
    id: root
    readonly property bool isSection: true
    property string header
    property string headerIcon
    property string footer
    property bool isCollapsible: false
    property bool isExpanded: true
    default property alias content: rows.data
    property Item form: null
    readonly property bool grouped: !(form?.columns ?? false)
    Component.onCompleted: { form = Tools.ancestor(root, "isForm"); ready.start(); }
    width: parent?.width ?? 400
    spacing: 6
    Timer { id: ready; property bool done: false; interval: 50; onTriggered: done = true } // No movement while the page appears

    SControl {
        id: head
        visible: root.header !== ""
        width: root.isCollapsible ? parent.width : title.width + 24
        height: title.implicitHeight + 6
        focusable: root.isCollapsible
        enabled: true
        role: root.isCollapsible ? Accessible.Button : Accessible.Heading
        label: root.header
        Accessible.checkable: root.isCollapsible
        Accessible.checked: root.isExpanded
        onClicked: if (root.isCollapsible) root.isExpanded = !root.isExpanded
        Keys.onLeftPressed: event => { if (root.isCollapsible) root.isExpanded = false; else event.accepted = false; }
        Keys.onRightPressed: event => { if (root.isCollapsible) root.isExpanded = true; else event.accepted = false; }
        plate: root.isCollapsible ? bed : null
        Rectangle {
            id: bed
            anchors.fill: parent; radius: Theme.radius.small; visible: root.isCollapsible
            color: head.down ? Theme.fill : head.hovered ? Theme.fill2 : "transparent"
            SFocusRing { shown: head.focusVisible; gap: -1 }
        }
        Row {
            id: title
            x: root.grouped ? 10 : root.isCollapsible ? 4 : 0
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            SIcon { visible: root.headerIcon !== ""; name: root.headerIcon; size: Theme.textSize("headline") + 4; color: Theme.label2; anchors.verticalCenter: parent.verticalCenter }
            SText { text: root.header; style: "headline"; Accessible.ignored: true }
        }
        SIcon {
            visible: root.isCollapsible
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            name: "chevron_right"; size: Theme.textSize("headline") + 5
            color: Theme.label2
            rotation: root.isExpanded ? 90 : 0
            Behavior on rotation { SSpring { response: 0.35; dampingFraction: 0.7; epsilon: 0.1 } }
        }
    }
    Item {
        id: window
        property real openness: root.isExpanded || !root.isCollapsible ? 1 : 0
        Behavior on openness { enabled: ready.done; SSpring { response: 0.35; epsilon: 0.001 } }
        width: parent.width
        height: rows.height * openness
        visible: openness > 0.004
        enabled: root.isExpanded || !root.isCollapsible // Tab must not go into a closed section
        opacity: Math.max(0, Math.min(1, openness * 1.6 - 0.6))
        clip: openness < 0.999
        Rectangle {
            anchors.fill: parent
            visible: root.grouped
            radius: Theme.radius.card
            color: root.form?.cardColor ?? Theme.groupedBg
            border.width: 1
            border.color: Theme.separator
        }
        Column {
            id: rows
            y: (window.height - height) * 0.3 // Slides out from under the header
            width: parent.width
            topPadding: root.grouped ? 3 : 0
            bottomPadding: topPadding
            spacing: root.grouped ? 0 : root.form?.spacing2 ?? 9
        }
        Repeater { // Lines between rows
            model: root.grouped ? rows.children.length : 0
            Rectangle {
                required property int index
                readonly property Item row: rows.children[index] ?? null
                visible: row !== null && row.visible && row.height > 0 && row.y > rows.topPadding + 1
                x: 12; y: rows.y + (row?.y ?? 0)
                width: rows.width - 24; height: 1
                color: Theme.separator
            }
        }
    }
    SText {
        visible: text !== "" && window.visible
        leftPadding: root.grouped ? 12 : (root.form?.labelColumn ?? 0) + (root.form ? 10 : 0)
        width: parent.width
        text: root.footer
        style: "subheadline"; level: "secondary"; wrapMode: Text.WordWrap
    }
}
