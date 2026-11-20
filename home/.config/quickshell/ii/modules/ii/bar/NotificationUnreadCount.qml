import QtQuick
import qs.services
import qs.modules.common
import qs.kit

SIcon {
    id: root
    readonly property bool showUnreadCount: Config.options.bar.indicators.notifications.showUnreadCount
    name: Notifications.silent ? "notifications_paused" : "notifications"
    size: Appearance.font.pixelSize.larger

    Rectangle {
        visible: !Notifications.silent && Notifications.unread > 0
        anchors {
            right: parent.right
            top: parent.top
            rightMargin: root.showUnreadCount ? 0 : 1
            topMargin: root.showUnreadCount ? 0 : 3
        }
        implicitHeight: root.showUnreadCount ? Math.max(count.implicitWidth, count.implicitHeight) : 8
        implicitWidth: implicitHeight
        radius: height / 2
        color: root.color

        SText {
            id: count
            visible: root.showUnreadCount
            anchors.centerIn: parent
            style: "caption"
            color: Theme.onColor(parent.color)
            text: Notifications.unread
        }
    }
}
