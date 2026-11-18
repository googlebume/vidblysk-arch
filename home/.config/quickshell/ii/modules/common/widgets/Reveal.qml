import QtQuick
import QtQuick.Layouts
import qs.kit

/**
 * Opens and closes an item of a layout with a spring: its height and opacity. In a RevealColumn also the gap above it.
 * Rows and sections of the settings have one, set their `shown` instead of `visible`.
 */
QtObject {
    id: root
    required property Item row
    property bool shown: true
    property bool used: !shown // Until the first closing the row is left alone: it may have a `visible` of its own
    property bool ready: false // A page opens with its rows in place
    property real open: shown ? 1 : 0
    readonly property bool moving: open < 0.999
    readonly property real tall: row.implicitHeight * open

    Behavior on open {
        enabled: root.ready
        SSpring { epsilon: 0.001 }
    }
    onTallChanged: place()
    onOpenChanged: place()
    onShownChanged: {
        used = true;
        place();
    }
    Component.onCompleted: {
        place();
        Qt.callLater(() => ready = true);
    }

    function place(): void {
        if (!used && shown) return;
        const height = moving ? Math.max(0, tall) : -1; // -1: up to the layout again
        row.Layout.minimumHeight = height;
        row.Layout.preferredHeight = height;
        row.Layout.maximumHeight = height;
        row.visible = shown || open > 0.001;
        (row.parent as RevealColumn)?.arrange();
    }

    readonly property list<Binding> looks: [
        Binding { target: root.row; property: "clip"; value: true; when: root.moving },
        Binding { target: root.row; property: "opacity"; value: Math.max(0, Math.min(1, root.open * 1.4 - 0.4)); when: root.moving }
    ]
}
