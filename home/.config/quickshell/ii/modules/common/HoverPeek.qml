import QtQuick

/**
 * Opens a panel while its bar button is hovered and closes it after the pointer has left both.
 * A click pins it: from then on it behaves like a panel opened by click.
 * Hovering never takes the place of a popup that was opened or pinned on purpose (owner.popupHeld()), only of another hovered one.
 */
Timer {
    id: root
    required property QtObject owner
    required property string flag // The bool property of the owner that opens the panel
    property string mode: "click" // Or "hover"
    property bool enabled: true
    property bool active: false // Open by hover only, not pinned
    property Item target: null // The hovered button
    property bool inPanel: false
    readonly property bool open: owner[flag]
    readonly property bool inside: target !== null || inPanel

    function track(button, hovered) {
        if (!hovered) { // Another screen's button may have taken over already
            if (root.target === button) root.target = null;
            return;
        }
        if (root.mode !== "hover" || !root.enabled) return;
        if (!root.open && root.owner.popupHeld()) return;
        if (!root.open) root.active = true; // Before opening, so the panel doesn't start as a pinned one
        root.target = button;
        root.owner[root.flag] = true;
    }
    function click() {
        if (root.active) root.active = false;
        else root.owner[root.flag] = !root.open;
    }
    function pin() {
        root.active = false;
    }
    function show() {
        root.active = false;
        root.owner[root.flag] = true;
    }
    function closePeek() {
        if (root.active) root.owner[root.flag] = false;
    }

    interval: 280 // Time to get from the button to the panel
    onTriggered: closePeek()
    onInsideChanged: {
        if (inside) stop();
        else if (active) restart();
    }
    onEnabledChanged: if (!enabled) pin()
    onOpenChanged: {
        if (open) return;
        stop();
        active = false;
        inPanel = false;
    }
}
