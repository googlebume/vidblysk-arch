import qs
import qs.kit
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: notificationPopup

    PanelWindow {
        id: root
        readonly property var motion: Config.options.appearance.apple.motion
        readonly property bool flows: (motion.notificationStyle === "general" ? motion.panelStyle : motion.notificationStyle) === "flow" && motion.windowAnimations && !Theme.reduceMotion // As in PanelFlow
        readonly property bool filled: Notifications.popupList.length > 0
        property bool lingers: false // Hyprland does not animate the window then: it stays until the last card has moved out
        onFilledChanged: if (filled) lingers = true; else if (!flows) lingers = false
        Timer {
            running: root.lingers && !root.filled
            interval: Appearance.animation.elementMove.duration
            onTriggered: root.lingers = false
        }
        visible: (filled || (flows && lingers)) && !GlobalStates.screenLocked
        screen: Quickshell.screens.find(s => Config.options.notifications.monitor.enable ? s.name === Config.options.notifications.monitor.name : s.name === Hyprland.focusedMonitor?.name) ?? null

        WlrLayershell.namespace: "quickshell:notificationPopup"
        WlrLayershell.layer: WlrLayer.Overlay
        exclusiveZone: 0

        anchors {
            top: true
            right: true
            bottom: true
        }

        mask: Region {
            item: root.filled ? listview.contentItem : null
        }

        color: "transparent"
        implicitWidth: Appearance.sizes.notificationPopupWidth

        NotificationListView {
            id: listview
            anchors {
                top: parent.top
                bottom: parent.bottom
                right: parent.right
                rightMargin: 4
                topMargin: 4
            }
            implicitWidth: parent.width - Appearance.sizes.elevationMargin * 2
            popup: true
            keepsLeaving: root.flows
            Binding { // The drop is the appearance
                target: listview.add
                property: "enabled"
                value: false
                when: root.flows
            }
        }
    }
}
