pragma Singleton
import QtQuick
import Quickshell

/** The popup that flows back into its button. Only one at a time: a pointer that runs along the bar must not leave a row of windows. */
Singleton {
    id: root
    property QtObject popup: null
    function take(next: QtObject): void {
        if (popup && popup !== next && !popup.wanted) popup.lingers = false;
        popup = next;
    }
}
