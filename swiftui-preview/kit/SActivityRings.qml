import QtQuick

/** Rings in the manner of the activity rings of watchOS: `rings: [{ value, color, label }]`, from the outer one. 1 is the goal, more is shown as full */
Item {
    id: root
    property var rings: []
    property real thickness: width * 0.115
    implicitWidth: 110
    implicitHeight: 110
    Accessible.role: Accessible.Graphic
    Accessible.name: rings.map(r => `${r.label ?? ""} ${Math.round(r.value * 100)} %`).join(", ")
    Repeater {
        model: root.rings.length // By number, so that a change of a value moves the ring and does not make it anew
        Item {
            id: ring
            required property int index
            readonly property var spec: root.rings[index] ?? { value: 0, color: Theme.gray }
            property real shown: Math.max(0.001, Math.min(1, spec.value))
            anchors.fill: parent
            anchors.margins: index * (root.thickness + 2)
            Behavior on shown { SSpring { response: 0.7; epsilon: 0.0005 } }
            SProgressRing { anchors.fill: parent; thickness: root.thickness; color: Qt.alpha(ring.spec.color, 0.22) }
            SProgressRing { anchors.fill: parent; thickness: root.thickness; sweep: 360 * ring.shown; gradientSweep: 360; colors: [ring.spec.color, Theme.mix(Qt.color(ring.spec.color), "#ffffff", 0.3)] }
        }
    }
}
