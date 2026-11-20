import QtQuick
import qs.modules.common
import qs.kit

Item {
    id: root
    required property string iconName
    required property double percentage
    property int warningThreshold: 100
    property bool warning: percentage * 100 >= warningThreshold
    implicitHeight: ring.height
    implicitWidth: Appearance.sizes.verticalBarWidth

    SProgressRing { // Track
        anchors.fill: ring
        thickness: ring.thickness
        color: Theme.fill2
    }
    SProgressRing {
        id: ring
        anchors.centerIn: parent
        width: 24
        height: 24
        thickness: 2
        sweep: 360 * Math.max(0, Math.min(1, root.percentage))
        color: root.warning ? Theme.destructive : Theme.label
    }
    SIcon {
        anchors.centerIn: parent
        name: root.iconName
        filled: true
        size: 13
    }
}
