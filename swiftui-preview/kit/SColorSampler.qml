import QtQuick
import QtQuick.Effects
import QtQuick.Templates as T

/** The eyedropper: takes a color from a picture of `target`, that is from this window only. Escape cancels, arrows move by a pixel. */
T.Popup {
    id: root
    property Item target: Theme.backdrop
    property var picture: null
    property point at
    property color color: "transparent"
    property bool ready: false
    signal sampled(color value)
    function start(): void {
        ready = false;
        target.grabToImage(r => { picture = r; board.loadImage(r.url); root.open(); });
    }
    function look(x: real, y: real): void {
        at = Qt.point(Math.max(0, Math.min(width - 1, x)), Math.max(0, Math.min(height - 1, y)));
        if (!ready) return;
        const d = board.getContext("2d").getImageData(Math.floor(at.x), Math.floor(at.y), 1, 1).data;
        color = Qt.rgba(d[0] / 255, d[1] / 255, d[2] / 255, 1);
    }
    function take(): void { if (!ready) return; const c = color; close(); sampled(c); }

    parent: T.Overlay.overlay
    width: target?.width ?? 0
    height: target?.height ?? 0
    padding: 0
    modal: true
    dim: false
    focus: true
    z: 1000
    closePolicy: T.Popup.CloseOnEscape
    onClosed: { board.unloadImage(picture.url); picture = null; }
    contentItem: Item {
        focus: true
        Accessible.role: Accessible.Pane
        Accessible.name: Theme.tr("Піпетка")
        Accessible.description: String(root.color)
        Keys.onPressed: event => {
            const by = event.modifiers & Qt.ShiftModifier ? 10 : 1;
            const to = { [Qt.Key_Left]: [-by, 0], [Qt.Key_Right]: [by, 0], [Qt.Key_Up]: [0, -by], [Qt.Key_Down]: [0, by] }[event.key];
            if (to) root.look(root.at.x + to[0], root.at.y + to[1]);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) root.take();
            else return;
            event.accepted = true;
        }
        Canvas {
            id: board
            anchors.fill: parent
            canvasSize: Qt.size(root.width, root.height)
            onImageLoaded: if (root.picture && isImageLoaded(root.picture.url)) requestPaint()
            onPaint: {
                if (!root.picture || !isImageLoaded(root.picture.url)) return;
                const c = getContext("2d");
                c.drawImage(root.picture.url, 0, 0, width, height);
                root.ready = true;
                root.look(root.at.x, root.at.y);
            }
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.BlankCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPositionChanged: event => root.look(event.x, event.y)
            onPressed: event => root.look(event.x, event.y)
            onReleased: event => event.button === Qt.RightButton ? root.close() : root.take()
        }
        Rectangle { // The loupe: nine pixels wide
            id: loupe
            visible: root.ready
            x: root.at.x - width / 2
            y: root.at.y - height / 2
            width: 108; height: 108; radius: 54
            color: root.color
            border { width: 1; color: Theme.controlBorder }
            Rectangle { id: round; anchors.fill: zoomed; radius: width / 2; visible: false; layer.enabled: true }
            Item {
                id: zoomed
                anchors { fill: parent; margins: 6 }
                layer.enabled: true
                layer.effect: MultiEffect { maskEnabled: true; maskSource: round; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
                ShaderEffectSource {
                    anchors.fill: parent
                    sourceItem: root.ready ? board : null
                    sourceRect: Qt.rect(Math.floor(root.at.x) - 4, Math.floor(root.at.y) - 4, 9, 9)
                    textureSize: Qt.size(9, 9)
                    smooth: false
                }
            }
            Rectangle { anchors.centerIn: parent; width: 12; height: 12; color: "transparent"; border { width: 1.5; color: Theme.onColor(root.color) } }
            Rectangle {
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 6 }
                width: hex.width + 14; height: hex.height + 6; radius: Theme.radius.small
                color: Theme.raisedBg
                border { width: 1; color: Theme.separator }
                SText { id: hex; anchors.centerIn: parent; text: String(root.color).toUpperCase(); font.family: Theme.monoFamily; style: "callout" }
            }
        }
    }
}
