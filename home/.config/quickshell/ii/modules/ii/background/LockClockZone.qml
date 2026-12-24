import qs.services
import qs.modules.common
import qs.modules.ii.background.widgets.clock
import QtQuick

/** Tells LockWidgets where the clock of the lock screen is. The digits change their width each minute: the zone only grows until the clock itself changes, or the widgets beside it would move with it. */
QtObject {
    id: root
    required property string screenName
    required property ClockWidget clock // null: there is none
    readonly property rect area: clock && clock.locked && clock.look !== "none" ? clock.area : Qt.rect(0, 0, 0, 0)
    readonly property string kind: JSON.stringify([Config.options.lock.clock, clock?.foundPlace ?? null, clock?.screenWidth ?? 0, clock?.screenHeight ?? 0])
    property string known: ""
    property rect told
    onAreaChanged: Qt.callLater(tell)
    onKindChanged: Qt.callLater(tell)
    Component.onCompleted: Qt.callLater(tell)
    function tell(): void {
        if (Config.options.lock.clock.look === "none") {
            known = "";
            return LockWidgets.occupy(screenName, "clock", null);
        }
        if (area.width < 2) return; // Not laid out yet
        const x = Math.min(area.x, told.x), y = Math.min(area.y, told.y);
        told = known === kind ? Qt.rect(x, y, Math.max(area.right, told.right) - x, Math.max(area.bottom, told.bottom) - y) : area;
        known = kind;
        LockWidgets.occupy(screenName, "clock", told);
    }
}
