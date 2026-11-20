import qs.modules.common
import qs.services
import qs.kit
import QtQuick
import QtQuick.Layouts
import qs.modules.ii.bar as Bar

MouseArea {
    id: root
    property bool borderless: Config.options.bar.borderless
    readonly property var chargeState: Battery.chargeState
    readonly property bool isCharging: Battery.isCharging
    readonly property bool isPluggedIn: Battery.isPluggedIn
    readonly property real percentage: Battery.percentage
    readonly property bool isLow: percentage <= Config.options.battery.low / 100

    implicitHeight: column.implicitHeight
    hoverEnabled: !Config.options.bar.tooltips.clickToShow
    cursorShape: Config.options.bar.tooltips.clickToShow ? Qt.PointingHandCursor : Qt.ArrowCursor

    Accessible.role: Accessible.Indicator
    Accessible.name: `${Translation.tr("Battery")} ${Math.round(percentage * 100)}%`

    Column {
        id: column
        anchors.centerIn: parent
        spacing: 1

        Rectangle { // Fills up from below
            anchors.horizontalCenter: parent.horizontalCenter
            width: 16
            height: 28
            radius: Theme.radius.small
            color: Theme.fill2
            border.width: 1
            border.color: Theme.controlBorder

            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 2 }
                height: Math.max(2, (parent.height - 4) * Math.min(1, root.percentage))
                radius: Theme.concentric(parent.radius, 2)
                color: root.isLow && !root.isCharging ? Theme.destructive : root.isCharging ? Theme.success : Theme.label
            }
            SIcon {
                anchors.centerIn: parent
                visible: root.isCharging
                name: "bolt"
                filled: true
                size: 13
            }
        }
        SText {
            anchors.horizontalCenter: parent.horizontalCenter
            style: "caption"
            text: Math.round(root.percentage * 100)
        }
    }

    Bar.BatteryPopup {
        id: batteryPopup
        hoverTarget: root
    }
}
