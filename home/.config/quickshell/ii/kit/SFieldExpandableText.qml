import QtQuick

/** Text with .lineLimit(n) and a "more" button at the end, which is there only when something is cut */
Item {
    id: root
    property string text
    property string style: "body"
    property int lineLimit: 3
    property bool isExpanded: false
    property string moreLabel: Theme.tr("Ще")
    property string lessLabel: Theme.tr("Згорнути")
    readonly property bool overflows: full.lineCount > lineLimit
    implicitWidth: 320
    implicitHeight: view.height + (overflows ? button.height + 2 : 0)
    SText { id: full; visible: false; width: root.width; text: root.text; style: root.style; wrapMode: Text.WordWrap } // Measures
    Item {
        id: view
        width: parent.width
        height: root.isExpanded || !root.overflows ? full.implicitHeight : cut.implicitHeight
        clip: true
        Behavior on height { enabled: root.visible && root.overflows; SSpring { response: 0.35 } }
        SText { id: cut; visible: !root.isExpanded && view.height <= implicitHeight + 1; width: parent.width; text: root.text; style: root.style; wrapMode: Text.WordWrap; maximumLineCount: root.lineLimit; elide: Text.ElideRight }
        SText { visible: !cut.visible; width: parent.width; text: root.text; style: root.style; wrapMode: Text.WordWrap }
    }
    SControl {
        id: button
        visible: root.overflows
        anchors.bottom: parent.bottom
        width: name.implicitWidth; height: name.implicitHeight + 4
        label: root.isExpanded ? root.lessLabel : root.moreLabel
        cursorShape: Qt.PointingHandCursor
        onClicked: root.isExpanded = !root.isExpanded
        SText { id: name; anchors.verticalCenter: parent.verticalCenter; text: button.label; style: root.style; color: Theme.link; opacity: button.down ? 0.55 : 1; font.underline: button.hovered }
        SFocusRing { shown: button.focusVisible; targetRadius: 3; gap: 0 }
    }
}
