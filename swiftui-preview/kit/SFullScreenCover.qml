import QtQuick

/** .fullScreenCover(isPresented:). Covers the window. Comes from below, or grows out of `source` as .navigationTransition(.zoom). */
SSheetPresenter {
    id: root
    property color background: Theme.windowBg
    default property alias body: inner.data
    readonly property alias card: card
    dims: true
    response: 0.46
    dampingFraction: source ? 0.9 : 1
    Rectangle {
        id: card
        readonly property rect origin: root.visible && root.source ? root.rectOf(root.source) : Qt.rect(0, 0, 0, 0)
        readonly property real shift: Theme.reduceMotion ? 1 : root.reveal
        readonly property bool zooms: root.source !== null
        x: zooms ? root.lerp(origin.x, 0, shift) : 0
        y: zooms ? root.lerp(origin.y, 0, shift) : root.lerp(root.height, 0, shift)
        width: Math.max(1, zooms ? root.lerp(origin.width, root.width, shift) : root.width)
        height: Math.max(1, zooms ? root.lerp(origin.height, root.height, shift) : root.height)
        radius: zooms ? root.lerp(root.source?.radius ?? Theme.radius.card, 0, Math.min(1, shift)) : 0
        opacity: Theme.reduceMotion ? root.reveal : zooms ? Math.min(1, root.reveal * 6) : 1
        color: root.background
        clip: true
        MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor; hoverEnabled: true; acceptedButtons: Qt.AllButtons; onWheel: wheel => wheel.accepted = true }
        Item { // The content keeps the size of the window and is scaled, text does not reflow on the way
            id: inner
            width: root.width; height: root.height
            transformOrigin: Item.TopLeft
            scale: card.zooms ? card.width / Math.max(1, root.width) : 1
        }
    }
}
