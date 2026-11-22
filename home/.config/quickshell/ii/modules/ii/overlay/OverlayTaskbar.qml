pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

Rectangle {
    id: root

    property real padding: 8

    opacity: GlobalStates.overlayOpen ? 1 : 0
    implicitWidth: contentRow.implicitWidth + (padding * 2)
    implicitHeight: contentRow.implicitHeight + (padding * 2)
    color: Appearance.glass.overlay.color
    radius: Appearance.rounding.large
    border.color: Appearance.colors.colLayer0Border
    border.width: 1

    GlassRim {}

    Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }

    RowLayout {
        id: contentRow
        anchors {
            fill: parent
            margins: root.padding
        }
        spacing: 6

        Row {
            spacing: 4
            Repeater {
                model: ScriptModel {
                    values: OverlayContext.availableWidgets
                }
                delegate: WidgetButton {}
            }
        }

        Separator {}
        TimeWidget {}
        Separator {
            visible: Battery.available
        }
        BatteryWidget {
            visible: Battery.available
        }
    }

    component Separator: Rectangle {
        implicitWidth: 1
        color: Theme.separator
        Layout.fillHeight: true
        Layout.topMargin: 10
        Layout.bottomMargin: 10
    }

    component TimeWidget: SText {
        Layout.alignment: Qt.AlignVCenter
        Layout.leftMargin: 8
        Layout.rightMargin: 6
        text: DateTime.time
        style: "title"
        font.features: ({ tnum: 1 })
    }

    component BatteryWidget: Row {
        id: batteryWidget
        Layout.alignment: Qt.AlignVCenter
        Layout.leftMargin: 6
        Layout.rightMargin: 6
        spacing: 2
        readonly property color ink: Battery.isLowAndNotCharging ? Theme.destructive : Theme.label

        SIcon {
            anchors.verticalCenter: parent.verticalCenter
            filled: true
            name: Battery.isCharging ? "bolt" : "battery_android_full"
            color: batteryWidget.ink
            size: 24
        }
        SText {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(Battery.percentage * 100) + "%"
            color: batteryWidget.ink
            style: "title2"
            font.features: ({ tnum: 1 })
        }
    }

    component WidgetButton: OverlayButton {
        id: widgetButton
        required property var modelData
        readonly property string identifier: modelData.identifier

        icon: modelData.materialSymbol
        label: modelData.title
        checkable: true
        toggled: Persistent.states.overlay.open.includes(identifier)
        size: 44
        iconSize: 24
        radius: Theme.concentric(root.radius, root.padding)
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onRightClicked: OverlayContext.requestCenter(identifier)
        onClicked: {
            if (widgetButton.toggled) {
                Persistent.states.overlay.open = Persistent.states.overlay.open.filter(type => type !== identifier);
            } else {
                Persistent.states.overlay.open.push(identifier);
            }
        }
    }
}
