pragma ComponentBehavior: Bound
import QtQuick
import qs.kit
import qs.services
import qs.modules.common

/**
 * Close, minimize and zoom of a window in the Apple design. The last two act on the active window, and that's the one under the pointer.
 */
Item {
    id: root
    property bool windowActive: true
    property bool closeOnly: false
    property bool resizable: true
    property real circleSize: Appearance.sizes.windowControl
    property real edge: 6 // Around the row, belongs to the outer buttons
    signal closeRequested()
    signal minimizeRequested()
    signal zoomRequested()
    onMinimizeRequested: WindowActions.minimize()
    onZoomRequested: WindowActions.zoom()

    readonly property real pitch: circleSize + 8
    implicitWidth: circleSize + edge * 2 + (closeOnly ? 0 : pitch * 2)
    implicitHeight: 32

    HoverHandler {
        id: groupHover
    }

    component Circle: SControl {
        id: circle
        required property int place
        required property color fill
        required property string kind
        readonly property bool liquidApart: true // Red into yellow into green would only look dirty

        // With the reach the areas touch each other and the edges. Without it they keep the gap of the circles, so SLiquid sees all the free room
        reach: 4
        x: place === 0 ? reach : root.edge + root.pitch * place
        y: reach
        width: root.circleSize + (place === 1 ? 0 : root.edge - reach)
        height: root.height - reach * 2
        focusOnPress: false
        opacity: 1
        // The circle is liquid, not the area of the press. So no `plate` here, the calls of SControl are made for the circle
        onPressed: SLiquid.press(disc, keyDown ? disc.width / 2 : pressPoint.x - disc.x, keyDown ? disc.height / 2 : pressPoint.y - disc.y)
        onPressPointChanged: if (!keyDown) SLiquid.move(disc, pressPoint.x - disc.x, pressPoint.y - disc.y)
        onReleased: SLiquid.release(disc)
        onKeyDownChanged: if (!keyDown) SLiquid.release(disc) // The focus may leave while the key is down

        Item {
            id: disc
            readonly property Item plate: face
            x: circle.place === 0 ? root.edge - circle.reach : 0
            anchors.verticalCenter: parent.verticalCenter
            width: root.circleSize
            height: width

            Rectangle {
                id: face
                readonly property bool lit: circle.enabled && (root.windowActive || groupHover.hovered || circle.focusVisible)
                z: -1 // The light of the press goes between it and the symbol
                anchors.fill: parent
                radius: width / 2
                color: !lit ? Theme.mix(Theme.windowBg, Theme.label, 0.2) : circle.down && !Theme.liquidGlass ? Theme.mix(circle.fill, "#000000", 0.25) : circle.fill
                border.width: 1
                border.color: Qt.rgba(0, 0, 0, 0.14)
                Behavior on color { enabled: !circle.down; SFade {} }
                FocusRing {
                    shown: circle.focusVisible
                }
            }
            Canvas { // Drawn, not from the icon font: a letter doesn't sit in the middle of the circle
                anchors.fill: parent
                visible: circle.enabled && (groupHover.hovered || circle.down || circle.focusVisible)
                onPaint: {
                    const c = getContext("2d"), m = width / 2, r = width * 0.2;
                    c.reset();
                    c.strokeStyle = c.fillStyle = "rgba(0, 0, 0, 0.62)";
                    c.lineWidth = Math.max(1.3, width * 0.11);
                    c.lineCap = "round";
                    c.beginPath();
                    if (circle.kind === "close") {
                        c.moveTo(m - r, m - r); c.lineTo(m + r, m + r);
                        c.moveTo(m + r, m - r); c.lineTo(m - r, m + r);
                        c.stroke();
                    } else if (circle.kind === "minimize") {
                        c.moveTo(m - r * 1.35, m); c.lineTo(m + r * 1.35, m);
                        c.stroke();
                    } else { // Two corners, apart along the diagonal
                        const a = m - r * 1.25, b = m + r * 1.25, side = r * 1.9;
                        c.moveTo(a, a); c.lineTo(a + side, a); c.lineTo(a, a + side); c.closePath();
                        c.moveTo(b, b); c.lineTo(b - side, b); c.lineTo(b, b - side); c.closePath();
                        c.fill();
                    }
                }
            }
        }
    }

    Circle {
        place: 0
        kind: "close"
        fill: Theme.red
        label: Translation.tr("Close window")
        onClicked: root.closeRequested()
    }
    Circle {
        visible: !root.closeOnly
        place: 1
        kind: "minimize"
        fill: Theme.yellow
        label: Translation.tr("Minimize window")
        onClicked: root.minimizeRequested()
    }
    Circle {
        visible: !root.closeOnly
        enabled: root.resizable
        place: 2
        kind: "zoom"
        fill: Theme.green
        label: Translation.tr("Maximize window")
        onClicked: root.zoomRequested()
    }
}
