import qs
import qs.modules.ii.sidebarRight.notifications
import QtQuick

/** Notifications. The cards sit right on the glass. They are built at the first opening, not with the shell. */
Loader {
    id: root
    property bool wanted: false
    readonly property bool opened: GlobalStates.sidebarRightOpen
    onOpenedChanged: if (opened) wanted = true
    Component.onCompleted: if (opened) wanted = true
    active: wanted
    sourceComponent: NotificationList {}
}
