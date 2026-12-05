import qs.kit
import QtQuick

/** A switch of a dialog that shows `source`, whatever a click asked for. */
SToggle {
    id: root
    property bool source
    width: parent?.width ?? 0
    toggleStyle: "switch"
    isOn: source
    onSourceChanged: isOn = source // A click breaks the binding
    onToggled: proof.restart()
    Timer { id: proof; interval: 3000; onTriggered: root.isOn = root.source } // It may have failed. If it is only slow, `source` tells later
}
