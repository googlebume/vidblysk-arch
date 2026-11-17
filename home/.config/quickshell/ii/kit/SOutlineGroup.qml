import QtQuick

/**
 * OutlineGroup(data, children:). A tree without its own scrolling: it is as tall as its open rows and grows with a spring.
 * items: [{ id, title, icon, children: [...] }]. `expanded` holds the ids of open branches.
 * Right opens or goes inside, Left closes or goes to the parent, with Alt all levels. Alt and a click on the triangle do the same.
 */
SList {
    id: root
    property var items: [] // `data` is taken by Item
    rows: items
    listStyle: "sidebar"
    showsScroller: false
    implicitHeight: contentHeight
    property bool ready: false
    height: implicitHeight
    Behavior on height { enabled: root.ready; SSpring { response: 0.35 } }
    Component.onCompleted: Qt.callLater(() => root.ready = true)
}
