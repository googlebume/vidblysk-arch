import QtQuick
import QtQuick.Effects
import "SHelpTag.js" as Shared

/** .help("…"). Declare inside of a control: `SButton { SHelpTag { text: "Поділитися" } }`. Comes after a delay, at once if a neighbour has just shown its own. */
Item {
    id: root
    property string text
    property Item target: null
    property real delay: 900
    property bool shown: false
    property point spot
    property Item home: null
    readonly property bool quiet: home?.saying === true // A slider shows its value on a tag of its own
    onQuietChanged: if (quiet) hide()

    Component.onCompleted: { home = target ?? parent; if (home && text !== home.label) home.Accessible.description = text; } // Not the name twice
    function show(): void {
        if (!home || text === "" || quiet || !hover.hovered) return;
        let top = home;
        while (top.parent) top = top.parent;
        parent = top;
        const p = home.mapToItem(top, hover.point.position.x, hover.point.position.y), box = home.mapToItem(top, 0, home.height);
        // Under the pointer, never over the control
        const y = Math.max(p.y + 18, box.y + 5), over = home.mapToItem(top, 0, 0).y - height - 5;
        spot = Qt.point(Math.max(6, Math.min(top.width - width - 6, p.x - 4)), y + height > top.height - 6 ? over : y);
        if (Shared.shown && Shared.shown !== root) Shared.shown.hide();
        Shared.shown = root;
        shown = true;
    }
    function hide(): void {
        wait.stop();
        if (!shown) return;
        shown = false;
        if (Shared.shown === root) Shared.shown = null;
        Shared.hiddenAt = Date.now();
    }
    Component.onDestruction: { if (Shared.shown === root) Shared.shown = null; if (hover) hover.parent = root; if (tap) tap.parent = root; } // Back to its owner, or Qt keeps 2 KB of each. They go before it when the control goes first
    HoverHandler {
        id: hover
        parent: root.home ?? root // Never null: without an owner the garbage collector takes it
        onHoveredChanged: {
            if (!hovered) return root.hide();
            if (Shared.shown || Date.now() - Shared.hiddenAt < 400) root.show(); else wait.restart();
        }
        property point last
        onPointChanged: { // Waits until the pointer rests. The signal also comes without a move, when something below it redraws
            const at = point.position, moved = Math.abs(at.x - last.x) + Math.abs(at.y - last.y) > 0.5;
            last = at;
            if (moved && wait.running) wait.restart();
        }
    }
    TapHandler { id: tap; parent: root.home ?? root; gesturePolicy: TapHandler.DragThreshold; onPressedChanged: if (pressed) root.hide() }
    Connections { target: root.home; ignoreUnknownSignals: true; function onPressed() { root.hide(); } } // A button takes the press before the handler
    Timer { id: wait; interval: root.delay; onTriggered: root.show() }

    x: spot.x; y: spot.y; z: 100000
    width: Math.min(260, words.implicitWidth + 14)
    height: sizer.height + 8
    visible: opacity > 0
    opacity: shown ? 1 : 0
    enabled: false
    Behavior on opacity { NumberAnimation { duration: Theme.duration(root.shown ? 90 : 140) } }
    SShadow { anchors.fill: parent; radius: 6; blur: 10; offset.y: 3; color: Theme.shadow; opacity: 0.6 }
    Rectangle { anchors.fill: parent; radius: 6; color: Theme.raisedBg; border.width: 1; border.color: Theme.increaseContrast ? Theme.controlBorder : Theme.separator }
    SText { id: words; visible: false; text: root.text; style: "subheadline" }
    SText { id: sizer; x: 7; y: 4; width: root.width - 14 + 1; text: root.text; style: "subheadline"; wrapMode: Text.WordWrap }
}
