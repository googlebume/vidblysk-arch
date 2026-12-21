import QtQuick
import Quickshell.Io

/**
 * A command that keeps up with a slider: requests made while it runs become one more run right after it.
 */
Process {
    id: root
    property bool again: false
    function request(): void {
        if (running) again = true;
        else running = true;
    }
    onExited: {
        if (!again) return;
        again = false;
        Qt.callLater(root.request);
    }
}
