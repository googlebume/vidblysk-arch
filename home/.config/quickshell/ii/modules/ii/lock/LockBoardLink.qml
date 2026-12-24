pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.kit
import QtQuick
import QtQuick.Window

/**
 * Between the bar with the password and the widgets of the lock screen, which lie in the window of the wallpaper and get no clicks there.
 * LockSurface.qml loads it by its path and knows nothing of LockWidgets: an error in the widgets must not take the lock screen away.
 */
Item {
    id: root
    required property Item surface // LockSurface: bar, preview, forceFieldFocus()
    readonly property string screenName: Screen.name

    readonly property rect bar: surface.bar
    onBarChanged: Qt.callLater(tell)
    onScreenNameChanged: Qt.callLater(tell)
    Component.onCompleted: Qt.callLater(tell)
    function tell(): void { if (screenName !== "" && bar.width > 0) LockWidgets.occupy(screenName, "bar", bar); }

    Repeater {
        model: root.surface.preview || !GlobalStates.screenLocked ? [] : LockWidgets.presses[root.screenName] ?? []
        MouseArea {
            required property var modelData
            x: modelData.x
            y: modelData.y
            width: modelData.width
            height: modelData.height
            cursorShape: Qt.PointingHandCursor
            Accessible.role: Accessible.Button
            Accessible.name: modelData.name
            Accessible.onPressAction: LockWidgets.press(modelData.action)
            onPressed: root.surface.forceFieldFocus()
            onClicked: LockWidgets.press(modelData.action)
            Rectangle { // The button itself does not know that it is pressed
                anchors.fill: parent
                radius: Math.min(width, height) / 2
                color: Theme.label
                opacity: parent.containsPress ? 0.2 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.duration(120) } }
            }
        }
    }
}
