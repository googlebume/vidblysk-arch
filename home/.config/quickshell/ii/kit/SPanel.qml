import QtQuick
import QtQuick.Effects

/**
 * A floating panel: UtilityWindow, or a dark HUD with panelStyle "hud". Does not block the window. Drag by the title, resize by the corner.
 * Content goes under the title and may use `ink`, `ink2` for its colors.
 */
SSheetPresenter {
    id: root
    property string title
    property string panelStyle: "utility" // utility, hud
    property real panelWidth: 240
    property real panelHeight: 0 // 0: as high as the content
    property bool resizable: false
    property point position: Qt.point(-1, -1) // -1: at the right edge
    property real padding: 12
    default property alias body: inner.data
    readonly property alias card: card
    readonly property bool hud: panelStyle === "hud"
    readonly property color ink: hud ? "#ffffff" : Theme.label
    readonly property color ink2: hud ? Qt.rgba(1, 1, 1, Theme.increaseContrast ? 0.9 : 0.7) : Theme.label2
    readonly property real inset: 8
    property bool placed: false

    modal: false
    trapsFocus: false
    takesFocus: false
    label: title
    response: 0.3
    onPresented: {
        if (!placed) { posX.snap(position.x < 0 ? width - panelWidth - 28 : position.x); posY.snap(position.y < 0 ? 90 : position.y); placed = true; }
        keepInside();
    }
    onWidthChanged: if (isPresented) keepInside()
    onHeightChanged: if (isPresented) keepInside()
    function limit(v: real, size: real, own: real): real { return Math.max(inset, Math.min(Math.max(inset, size - own - inset), v)); }
    function keepInside(): void {
        if (width <= 0 || drag.active) return;
        const x = limit(posX.target, width, card.width), y = limit(posY.target, height, card.height);
        if (x !== posX.target) posX.animateTo(x);
        if (y !== posY.target) posY.animateTo(y);
    }
    SSheetMotion { id: posX; response: 0.45; dampingFraction: 0.88 }
    SSheetMotion { id: posY; response: 0.45; dampingFraction: 0.88 }

    Item {
        id: card
        readonly property real liquidWall: Theme.radius.popup // See SLiquid
        x: posX.value; y: posY.value
        width: root.panelWidth
        height: root.panelHeight > 0 ? root.panelHeight : head.height + inner.childrenRect.height + root.padding * 2
        scale: Theme.reduceMotion ? 1 : root.lerp(0.94, 1, root.reveal)
        opacity: Math.max(0, Math.min(1, root.reveal))
        SGlass { anchors.fill: parent; visible: !root.hud; radius: Theme.radius.popup; backdrop: Theme.backdrop }
        SShadow { anchors.fill: parent; visible: root.hud; radius: Theme.radius.popup; blur: 28; offset.y: 8; color: Theme.shadow }
        SGlassBackdrop { id: frost; anchors.fill: parent; wanted: root.hud && root.visible && !Theme.reduceTransparency && !Theme.increaseContrast; backdrop: Theme.backdrop; blurRadius: 40 }
        ShaderEffect {
            anchors.fill: parent
            visible: root.hud && frost.active
            readonly property var under: frost
            readonly property size size: Qt.size(width, height)
            readonly property real radius: Theme.radius.popup
            readonly property real bend: 8
            readonly property real rim: 0.3
            readonly property color tint: Qt.rgba(0.08, 0.08, 0.09, 0.72)
            fragmentShader: Qt.resolvedUrl("../shaders/glass.frag.qsb")
        }
        Rectangle { anchors.fill: parent; visible: root.hud && !frost.active; radius: Theme.radius.popup; color: "#1c1c1e"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.5) }
        MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor; hoverEnabled: true; acceptedButtons: Qt.AllButtons; onPressed: root.forceActiveFocus(); onWheel: wheel => wheel.accepted = true }
        Item {
            id: head
            width: parent.width; height: Math.max(30, name.implicitHeight + 12)
            SText { id: name; anchors.centerIn: parent; width: parent.width - 64; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: root.title; style: "subheadline"; emphasized: true; color: root.ink }
            Rectangle { y: parent.height - 1; width: parent.width; height: 1; color: root.hud ? Qt.rgba(1, 1, 1, 0.14) : Theme.separator }
            DragHandler {
                id: drag
                property point start
                target: null
                dragThreshold: 2
                onActiveChanged: {
                    if (active) { start = Qt.point(posX.value, posY.value); return; }
                    const vx = posX.velocity(), vy = posY.velocity(), ex = posX.projected(), ey = posY.projected();
                    posX.animateTo(root.limit(ex, root.width, card.width), vx);
                    posY.animateTo(root.limit(ey, root.height, card.height), vy);
                }
                onCentroidChanged: if (active) {
                    const soft = (v, size, own) => { const to = root.limit(v, size, own); return to + posX.rubber(v - to, 160); };
                    posX.track(soft(start.x + centroid.scenePosition.x - centroid.scenePressPosition.x, root.width, card.width));
                    posY.track(soft(start.y + centroid.scenePosition.y - centroid.scenePressPosition.y, root.height, card.height));
                }
            }
            SControl {
                id: close
                x: 9; anchors.verticalCenter: parent.verticalCenter
                width: 14; height: 14
                focusOnPress: false
                reach: 4
                preventStealing: true // Pulled, it stretches, and the panel stays
                plate: face
                label: Theme.tr("Закрити панель")
                onClicked: root.requestDismiss()
                Rectangle { // Like SWindowButtons
                    id: face
                    anchors.fill: parent; radius: width / 2
                    color: Theme.mix(Theme.red, "#000000", close.down && !Theme.liquidGlass ? 0.25 : 0)
                    border.width: 1
                    border.color: Qt.rgba(0, 0, 0, 0.14)
                    SFocusRing { shown: close.focusVisible; targetRadius: parent.radius }
                }
                SIcon { anchors.centerIn: parent; name: "close"; size: 11; weight: 700; color: Qt.rgba(0, 0, 0, 0.62); visible: close.hovered || close.down || close.focusVisible }
            }
        }
        Item { id: inner; x: root.padding; y: head.height + root.padding; width: card.width - root.padding * 2; height: card.height - head.height - root.padding * 2 }
        Item { // Corner for the size
            visible: root.resizable
            anchors { right: parent.right; bottom: parent.bottom }
            width: 18; height: 18
            HoverHandler { cursorShape: Qt.SizeFDiagCursor }
            DragHandler {
                property size start
                target: null
                dragThreshold: 1
                onActiveChanged: if (active) start = Qt.size(card.width, card.height)
                onCentroidChanged: if (active) {
                    root.panelWidth = Math.max(160, Math.min(root.width - card.x - root.inset, start.width + centroid.scenePosition.x - centroid.scenePressPosition.x));
                    root.panelHeight = Math.max(90, Math.min(root.height - card.y - root.inset, start.height + centroid.scenePosition.y - centroid.scenePressPosition.y));
                }
            }
        }
    }
}
