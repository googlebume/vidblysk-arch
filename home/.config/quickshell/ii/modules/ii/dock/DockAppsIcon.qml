import QtQuick

// "Apps": a light tile with a grid of small colored apps
Rectangle {
    id: root
    readonly property real unit: width / 20
    anchors.fill: parent
    anchors.margins: parent ? parent.width * 0.04 : 0
    radius: width * 0.235
    border.width: Math.max(1, width / 60)
    border.color: Qt.rgba(0, 0, 0, 0.1)
    gradient: Gradient {
        GradientStop { position: 0; color: "#ffffff" }
        GradientStop { position: 1; color: "#dfe2e8" }
    }
    Grid {
        anchors.centerIn: parent
        columns: 3
        spacing: root.unit * 1.5
        Repeater {
            model: ["#ff453a", "#ff9f0a", "#ffd60a", "#30d158", "#40c8e0", "#0a84ff", "#5e5ce6", "#bf5af2", "#ff375f"]
            Rectangle {
                required property color modelData
                width: root.unit * 3.8
                height: width
                radius: width * 0.27
                color: modelData
            }
        }
    }
}
