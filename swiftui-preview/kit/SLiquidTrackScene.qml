import QtQuick

/** A colorful picture for controls of liquid glass to stand on. Give `picture` to them as `backdrop`: it does not contain them. */
Item {
    id: root
    readonly property alias picture: picture
    default property alias content: front.data
    property real padding: 26
    implicitHeight: front.childrenRect.height + padding * 2
    Item {
        id: picture
        anchors.fill: parent
        layer.enabled: true // Still: drawn once
        clip: true
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.mix(Theme.indigo, Theme.windowBg, 0.15) }
                GradientStop { position: 0.45; color: Theme.mix(Theme.pink, Theme.windowBg, 0.15) }
                GradientStop { position: 1; color: Theme.mix(Theme.orange, Theme.windowBg, 0.15) }
            }
        }
        Repeater { // Lines show how the glass bends
            model: Math.max(0, Math.ceil(root.width / 26) + 8)
            Rectangle { required property int index; x: index * 26 - 90; y: -40; width: 7; height: root.height + 80; rotation: 16; color: "#ffffff"; opacity: 0.16; antialiasing: true }
        }
        Repeater {
            model: [[0.08, 0.95, 230, Theme.cyan], [0.36, -0.05, 190, Theme.yellow], [0.68, 1.0, 260, Theme.purple], [0.95, 0.1, 210, Theme.teal]]
            Rectangle { required property var modelData; x: root.width * modelData[0] - width / 2; y: root.height * modelData[1] - height / 2; width: modelData[2]; height: width; radius: width / 2; color: modelData[3]; opacity: 0.55 }
        }
    }
    Item { id: front; anchors.fill: parent; anchors.margins: root.padding }
}
