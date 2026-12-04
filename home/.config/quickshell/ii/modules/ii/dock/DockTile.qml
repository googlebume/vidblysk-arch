import qs.kit
import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.common.widgets

/**
 * One place in the dock: an icon with the dot of a running app, or a separator. `start` and `restWidth` are
 * the place without the magnification.
 */
Item {
    id: root
    required property var host // The window of the dock
    property real start: 0
    property real restWidth: 0
    property bool separator: false
    property bool running: false
    property string label: ""
    property string icon: ""
    property Component drawing: null // Instead of the icon
    readonly property alias bouncing: jump.running
    signal activate(int button)

    function bounce(): void {
        if (!Appearance.reduceMotion) jump.restart();
    }

    property bool held: false // Follows the pointer
    function squash(): void { // Lands on the panel
        if (!Appearance.reduceMotion) landed.restart();
    }
    property real flat: 0
    SequentialAnimation {
        id: landed
        NumberAnimation { target: root; property: "flat"; to: 0.07; duration: Theme.duration(70); easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "flat"; to: 0; duration: Theme.duration(260); easing.type: Easing.OutBack }
    }
    z: held ? 1 : 0

    property bool ready: false
    Component.onCompleted: ready = true
    Behavior on start {
        enabled: root.ready && !root.held
        SSpring { response: 0.36; dampingFraction: 0.72 }
    }

    readonly property real zoom: restWidth > 0 ? width / restWidth : 1
    readonly property real iconTop: height - host.gap - host.baseline - host.iconSize * zoom
    x: host.warp(start)
    width: host.warp(start + restWidth) - x
    height: parent.height
    Accessible.role: separator ? Accessible.Separator : Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: activate(Qt.LeftButton)

    Item { // Loaded in the biggest size, so it stays sharp
        id: art
        visible: !root.separator
        readonly property real full: root.host.iconSize * 2
        width: full
        height: full
        x: (root.width - width) / 2
        y: root.height - root.host.gap - root.host.baseline - height - root.lift
        transformOrigin: Item.Bottom
        transform: Scale { origin.x: art.full / 2; origin.y: art.full; xScale: 1 + root.flat; yScale: 1 - root.flat }
        scale: root.zoom * appear * root.host.iconSize / full

        property real appear: 0
        NumberAnimation on appear {
            to: 1
            duration: Appearance.reduceMotion ? 0 : Theme.duration(260)
            easing.type: Easing.OutCubic
        }

        Image {
            id: image
            anchors.fill: parent
            source: root.icon
            sourceSize: Qt.size(art.full, art.full)
            fillMode: Image.PreserveAspectFit
            mipmap: true
            asynchronous: false // Qt crashes when two threads read the icon theme
        }
        Loader {
            anchors.fill: parent
            sourceComponent: root.drawing
        }
        Loader {
            active: root.host.pressed === root && root.icon !== ""
            anchors.fill: parent
            sourceComponent: ShaderEffect {
                readonly property var source: image
                fragmentShader: Quickshell.shellPath("assets/shaders/iconPress.frag.qsb")
            }
        }
    }

    property real lift: 0
    SequentialAnimation { // Until the app opens its window
        id: jump
        property int left: 0
        loops: 8
        NumberAnimation { target: root; property: "lift"; to: root.host.iconSize * 0.5; duration: Theme.duration(330); easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "lift"; to: 0; duration: Theme.duration(330); easing.type: Easing.InQuad }
    }
    onRunningChanged: if (running && jump.running) {
        jump.stop();
        land.start();
    }
    SequentialAnimation {
        id: land
        NumberAnimation { target: root; property: "lift"; to: 0; duration: Theme.duration(200); easing.type: Easing.InQuad }
        ScriptAction { script: root.squash() }
    }

    Rectangle { // Under the dot, where the glass is too clear or missing: then a mark of one color is lost on some background
        visible: root.running && root.host.look.sheer
        anchors { fill: dot; margins: -1.5 }
        radius: height / 2
        color: "black"
        opacity: 0.55
    }
    Rectangle { // Running
        id: dot
        visible: root.running
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - root.host.gap - height - Math.max(2, Math.floor((root.host.baseline - height) / 2))
        width: 4
        height: 4
        radius: height / 2
        color: root.host.look.sheer ? "white" : Theme.label
        opacity: root.host.look.sheer ? 1 : 0.8
    }

    Rectangle {
        visible: line.visible && root.host.look.sheer
        anchors { fill: line; margins: -1 }
        color: "black"
        opacity: 0.45
    }
    Rectangle {
        id: line
        visible: root.separator && root.restWidth > 0
        anchors.horizontalCenter: parent.horizontalCenter
        width: 1
        height: Math.round(root.host.panelHeight * 0.62)
        y: root.height - root.host.gap - (root.host.panelHeight + height) / 2
        color: root.host.look.sheer ? "white" : Theme.label
        opacity: Theme.increaseContrast || root.host.look.sheer ? 0.6 : 0.22
    }
}
