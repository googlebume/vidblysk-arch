import QtQuick

/** One example: the SwiftUI name, a note, and a live component in a card. Children are laid out in a Flow. */
Column {
    id: root
    property string title // SwiftUI API, for example ".buttonStyle(.bordered)"
    property string note
    property string result // Shows what the last action did
    default property alias content: flow.data
    property alias spacing2: flow.spacing
    property real padding2: 18
    width: parent?.width ?? 600
    spacing: 7
    SText { text: root.title; style: "headline"; width: parent.width; wrapMode: Text.Wrap }
    SText { visible: text !== ""; text: root.note; level: "secondary"; style: "callout"; width: parent.width; wrapMode: Text.WordWrap }
    Rectangle {
        width: parent.width
        height: flow.implicitHeight + root.padding2 * 2
        radius: Theme.radius.card
        color: Theme.groupedBg
        border.width: 1
        border.color: Theme.separator
        Flow { id: flow; x: root.padding2; y: root.padding2; width: parent.width - root.padding2 * 2; spacing: 14 }
    }
    SText { visible: text !== ""; text: root.result; style: "callout"; color: Theme.accent }
}
