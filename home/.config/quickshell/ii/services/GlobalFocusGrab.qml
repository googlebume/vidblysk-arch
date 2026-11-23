pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland

/**
 * Manages a HyprlandFocusGrab that's to be shared by all windows.
 * "Persistent" is for windows that should always be included but not closed on dismiss, like bar and onscreen keyboard.
 * "Dismissable" is for stuff like sidebars
 */ 
Singleton {
    id: root

    signal dismissed()

    property list<var> persistent: []
    property list<var> dismissable: []

    function dismiss() {
        root.dismissable = [];
        root.dismissed();
    }

    Component.onCompleted: {
        console.log("[GlobalFocusGrab] Initialized");
    }

    // One popup takes the place of another. Hyprland ends the grab when the focused window goes, and that would close the new one too
    function handOver() {
        handingOver.restart();
    }
    Timer {
        id: handingOver
        interval: 100 // Until the old window is gone
    }

    // A panel that got no focus must not lose the bar for long: a click outside the grab is swallowed, and the button under it never hears it
    property bool settled: false
    Timer {
        id: settling
        interval: 150
        onTriggered: root.settled = true
    }

    function addPersistent(window) {
        if (root.persistent.indexOf(window) === -1) {
            root.persistent.push(window);
        }
    }

    function removePersistent(window) {
        var index = root.persistent.indexOf(window);
        if (index !== -1) {
            root.persistent.splice(index, 1);
        }
    }

    function addDismissable(window) {
        if (root.dismissable.indexOf(window) === -1) {
            root.dismissable.push(window);
        }
    }

    function removeDismissable(window) {
        var index = root.dismissable.indexOf(window);
        if (index !== -1) {
            root.dismissable.splice(index, 1);
        }
    }

    // For panels that can open by hover. Until they are pinned they must not start a grab, only stay usable during another one
    function update(window, open, peeking) {
        if (!open || peeking) root.removeDismissable(window);
        if (!open || !peeking) root.removePersistent(window);
        if (open && peeking) root.addPersistent(window);
        else if (open) root.addDismissable(window);
    }

    HyprlandFocusGrab {
        id: grab
        // The content is a focus scope: active when anything in it is. A walk over all items left tens of MB of garbage
        windows: root.dismissable.every(w => !w?.focusable) || root.dismissable.some(w => w?.contentItem?.activeFocus) || root.settled ? [...root.dismissable, ...root.persistent] : [...root.dismissable]
        active: root.dismissable.length > 0 && !handingOver.running
        onActiveChanged: {
            root.settled = false;
            if (active) settling.restart();
            else settling.stop();
        }
        onCleared: () => {
            root.dismiss();
        }
    }

}
