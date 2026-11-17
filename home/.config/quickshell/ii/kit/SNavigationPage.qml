import QtQuick

/** A page for SNavigationStack: scrolls, has a large or an inline title. The large one gives its place to the inline one while scrolling. */
FocusScope {
    id: root
    property var stack: null
    property var value: undefined
    property string title // .navigationTitle
    property string subtitle // .navigationSubtitle
    property string titleDisplayMode: "automatic" // automatic, inline, large. automatic: large at the root of a stack
    property bool backHidden: false // .navigationBarBackButtonHidden
    default property alias content: column.data
    property alias scroll: scroll
    readonly property bool large: titleDisplayMode === "large" || (titleDisplayMode === "automatic" && value === undefined)
    readonly property real titleShown: !large ? 1 : Math.max(0, Math.min(1, (scroll.contentOffsetY + scroll.topInset - heading.height * 0.55) / 14))
    SScrollView {
        id: scroll
        anchors.fill: parent
        focus: true
        safeAreaTop: root.stack?.topInset ?? 0
        edgeColor: root.stack?.background ?? Theme.contentBg
        contentMargins: ({ bottom: 14 })
        label: root.title
        Column {
            width: parent.width
            Column {
                id: heading
                visible: root.large
                x: 16; width: parent.width - 32
                bottomPadding: 10
                transformOrigin: Item.Left
                scale: 1 + Math.min(0.12, Math.max(0, -scroll.vertical.over) / 700) // Grows a little when pulled
                SText { text: root.title; style: "largeTitle"; emphasized: true; width: parent.width; elide: Text.ElideRight; Accessible.role: Accessible.Heading }
                SText { visible: text !== ""; text: root.subtitle; level: "secondary"; width: parent.width; elide: Text.ElideRight }
            }
            Column { id: column; x: 16; width: parent.width - 32; spacing: 8 }
        }
    }
}
