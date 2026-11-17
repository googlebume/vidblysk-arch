import QtQuick

/** The bezel of every text field. style: roundedBorder, squareBorder, plain. borderShape: automatic, roundedRectangle, capsule */
Rectangle {
    id: root
    property string style: "roundedBorder"
    property string borderShape: "automatic"
    property var m: Theme.metrics("regular")
    property bool focused: false
    property bool invalid: false
    property bool readOnly: false
    property bool pointed: false
    readonly property bool bare: style === "plain"
    // A capsule is as small as its buttons, so it goes along with them. In the other shapes a button stops at the edge
    readonly property bool gives: !bare && borderShape === "capsule"
    readonly property Item bed: gives ? skin : null
    readonly property color fill: bare || readOnly ? "transparent" : Theme.controlBg
    radius: bare || style === "squareBorder" ? 0 : borderShape === "capsule" ? Math.min(height, m.height) / 2 : Math.min(m.radius, height / 2)
    color: gives ? "transparent" : fill
    border.width: bare || gives ? 0 : 1
    border.color: invalid ? Theme.destructive : pointed && !readOnly && !focused ? Theme.label3 : Theme.controlBorder
    Behavior on border.color { SFade {} }
    // An error shakes the field once, by a push of a spring
    property bool ready: false
    Component.onCompleted: ready = true
    onInvalidChanged: if (invalid && ready && visible) no.start()
    readonly property SShake no: SShake { target: root; strength: root.width > 200 ? 0.8 : 0.6 }
    // A field shows the ring after a click too: it says where the typing goes
    SHullRing { hull: root.bed; shown: root.focused && !root.bare; targetRadius: root.radius }
    SHull { id: skin; anchors.fill: parent; visible: root.gives; radius: root.radius; color: root.fill; borderColor: root.border.color; borderWidth: 1 }
    Rectangle { // The plain style has no bezel, so an error needs its own line
        visible: root.bare && root.invalid
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 1
        color: Theme.destructive
    }
}
