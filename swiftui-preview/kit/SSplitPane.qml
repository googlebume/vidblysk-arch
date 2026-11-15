import QtQuick

/** One pane of SSplitView: .frame(minWidth:idealWidth:maxWidth:) in the direction of the split */
FocusScope {
    property real minimum: 60
    property real ideal: -1 // -1: an equal part
    property real maximum: Infinity
    property bool collapsible: false
    property bool collapsed: false
    property real layoutPriority: 0 // The pane with the highest one takes the change of the size of the whole
    property real wanted: -1 // Set by the split view
    property string title: "" // Name for the divider
}
