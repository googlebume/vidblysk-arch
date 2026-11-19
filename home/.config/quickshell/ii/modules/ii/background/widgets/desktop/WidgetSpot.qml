import qs.kit
import QtQuick

/** The place of one delegate of WidgetRows, on its way to `target`. `presence` is 0 before it comes and after it went. */
QtObject {
    id: root
    required property WidgetRows rows
    required property string kind
    required property bool gone
    required property rect target
    property real x
    property real y
    property real width
    property real height
    property real presence: 0
    readonly property real grown: Theme.reduceMotion ? 1 : 0.4 + 0.6 * Math.max(0, presence)
    property bool placed: false

    function go(): void {
        if (gone) return; // It shrinks where it stood
        if (placed) rows.look();
        x = target.x;
        y = target.y;
        width = target.width;
        height = target.height;
    }
    onTargetChanged: if (placed) go()
    onGoneChanged: {
        go();
        presence = gone ? 0 : 1;
    }
    onPresenceChanged: if (gone && presence < 0.01) Qt.callLater(rows.drop, kind)
    Component.onCompleted: {
        go();
        placed = true;
        presence = 1;
    }
    Behavior on x { enabled: root.placed && root.rows.moving; SSpring { response: 0.4; dampingFraction: 0.82 } }
    Behavior on y { enabled: root.placed && root.rows.moving; SSpring { response: 0.4; dampingFraction: 0.82 } }
    Behavior on width { enabled: root.placed && root.rows.moving; SSpring { response: 0.4 } }
    Behavior on height { enabled: root.placed && root.rows.moving; SSpring { response: 0.4 } }
    Behavior on presence { enabled: root.rows.moving; SSpring { response: root.gone ? 0.25 : 0.4; dampingFraction: root.gone ? 1 : 0.75; epsilon: 0.001 } }
}
