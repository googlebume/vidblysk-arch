import QtQuick

/** ProgressView().progressViewStyle(.circular), indeterminate: eight fading spokes of macOS */
Item {
    id: root
    property real size: 16
    property color color: Theme.label2
    property bool running: true
    property int step: 0
    implicitWidth: size
    implicitHeight: size
    Accessible.role: Accessible.ProgressBar
    Accessible.name: Theme.tr("Завантаження")
    SSeen { id: eye; item: root; active: root.running && root.visible }
    Timer { interval: 90 * Theme.slow; repeat: true; running: root.running && root.visible && eye.seen; onTriggered: root.step = (root.step + 1) % 8 }
    Repeater {
        model: 8
        Rectangle {
            required property int index
            width: Math.max(1.5, root.size * 0.11)
            height: root.size * 0.28
            radius: width / 2
            x: root.size / 2 - width / 2
            color: root.color
            opacity: 0.2 + 0.8 * (1 - ((root.step - index + 8) % 8) / 8)
            transform: Rotation { origin.x: width / 2; origin.y: root.size / 2; angle: index * 45 }
        }
    }
}
