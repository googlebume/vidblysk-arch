pragma Singleton
import qs.modules.common
import qs.services
import QtQuick
import Quickshell
import Quickshell.Wayland

/**
 * Keeps the computer awake while `inhibit` is on.
 */
Singleton {
    id: root

    property alias inhibit: idleInhibitor.enabled
    inhibit: false
    readonly property real until: inhibit ? Persistent.states.idle.until : 0 // When it ends by itself, in ms. 0: only by hand

    Connections { // To the minute, with the clock that runs anyway
        target: root.until > 0 ? DateTime.clock : null
        function onDateChanged() { root.expire(); }
    }
    function expire(): void { if (until > 0 && Date.now() >= until - 500) toggleInhibit(false); }
    function keepFor(minutes: int): void { // 0: until it is turned off. It ends with a whole minute, as the clock does
        toggleInhibit(true);
        Persistent.states.idle.until = minutes > 0 ? Math.ceil(Date.now() / 60000 + minutes) * 60000 : 0;
    }

    Connections {
        target: Persistent
        function onReadyChanged() {
            if (!Persistent.isNewHyprlandInstance) {
                root.inhibit = Persistent.states.idle.inhibit;
                root.expire();
            } else {
                Persistent.states.idle.inhibit = root.inhibit;
            }
        }
    }

    function toggleInhibit(active = null) {
        if (active !== null) {
            root.inhibit = active;
        } else {
            root.inhibit = !root.inhibit;
        }
        Persistent.states.idle.inhibit = root.inhibit;
        Persistent.states.idle.until = 0;
    }

    IdleInhibitor {
        id: idleInhibitor
        window: PanelWindow {
            visible: root.inhibit // Each window has a graphics context of its own, several MB
            implicitWidth: 0
            implicitHeight: 0
            color: "transparent"
            // Just in case...
            anchors {
                right: true
                bottom: true
            }
            // Make it not interactable
            mask: Region {
                item: null
            }
        }
    }
}
