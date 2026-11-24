pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import Quickshell

StyledListView { // Scrollable window
    id: root
    property bool popup: false
    property bool keepsLeaving: false // A card that moves out keeps its content

    spacing: 8

    model: ScriptModel {
        values: root.popup ? Notifications.popupAppNameList : Notifications.appNameList
    }
    delegate: NotificationGroup {
        required property int index
        required property var modelData
        popup: root.popup
        width: ListView.view.width // https://doc.qt.io/qt-6/qml-qtquick-listview.html
        readonly property var kept: [] // Not a property that notifies, that would be a loop
        notificationGroup: {
            const group = popup ? Notifications.popupGroupsByAppName[modelData] : Notifications.groupsByAppName[modelData];
            if (!root.keepsLeaving) return group;
            if (group) kept[0] = group;
            return kept[0];
        }
    }
}
