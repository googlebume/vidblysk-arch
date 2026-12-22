import qs.modules.common
import qs.modules.common.widgets
import qs.services
import qs.modules.ii.sidebarRight.notifications
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root
    radius: Appearance.rounding.normal
    color: Appearance.apple ? "transparent" : Appearance.colors.colLayer1 // Notification cards sit right on the glass

    NotificationList {
        anchors.fill: parent
        anchors.margins: Appearance.apple ? 0 : 5
    }
}
