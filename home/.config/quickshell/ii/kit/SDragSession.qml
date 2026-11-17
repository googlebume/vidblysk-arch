import QtQuick
/** DragSession and DropInfo: what is carried and what will happen to it */
QtObject {
    property var items: []
    property string type: "item" // item, text, url, file
    property Item source: null
    property Item preview: null // Its picture, SDragPreview
    property bool external: false // From another app
    property string operation: "" // "" nowhere, copy, move, forbidden
    property int acceptedCount: items.length // A destination that takes only a part changes the badge
    property int modifiers: 0
    readonly property bool wantsCopy: (modifiers & Qt.ControlModifier) !== 0 || (modifiers & Qt.AltModifier) !== 0 // Option at the time of the drop
    property bool done: false
    property var landing: null // Where the preview flies to, a rect of the scene
}
