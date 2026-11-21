import qs.kit
import qs.modules.common.widgets
import qs.services
import QtQuick

Item {
    id: root

    NotificationListView { // Scrollable window
        id: listview
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: statusRow.top; bottomMargin: 8 }
        clip: true
        popup: false
    }
    SContentUnavailable {
        anchors.fill: listview
        visible: Notifications.list.length === 0 && listview.height > 80 // It would lie over the buttons below
        icon: Notifications.silent ? "notifications_paused" : "notifications"
        title: Translation.tr("No notifications")
    }

    Item {
        id: statusRow
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: silence.height

        SButton {
            id: silence
            borderShape: "circle"
            controlSize: "large"
            icon: "notifications_paused"
            label: Translation.tr("Do not disturb")
            toggled: Notifications.silent
            role: Accessible.CheckBox
            Accessible.checkable: true
            Accessible.checked: Notifications.silent
            onTriggered: Notifications.silent = !Notifications.silent
            SHelpTag { text: silence.label }
        }
        SText {
            anchors.centerIn: parent
            text: Translation.tr("Notifications: %1").arg(Notifications.list.length)
            level: "secondary"
        }
        SButton {
            id: clear
            anchors.right: parent.right
            borderShape: "circle"
            controlSize: "large"
            icon: "delete_sweep"
            intent: "destructive"
            label: Translation.tr("Clear all")
            enabled: Notifications.list.length > 0
            onTriggered: Notifications.discardAllNotifications()
            SHelpTag { text: clear.label }
        }
    }
}
