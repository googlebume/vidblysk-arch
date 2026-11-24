pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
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

    component Circle: AbstractButton {
        id: circle
        required property int place
        required property color fill
        required property string kind

        x: root.edge + root.pitch * place - (place === 0 ? root.edge : 4)
        width: root.circleSize + (place === 0 ? root.edge + 4 : place === 2 ? root.edge + 4 : 8)
        height: root.height
        focusPolicy: Qt.TabFocus
        hoverEnabled: true
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        Keys.onReturnPressed: click()
        Keys.onEnterPressed: click()

        Rectangle {
            id: disc
            readonly property bool lit: circle.enabled && (root.windowActive || groupHover.hovered || circle.visualFocus)
            x: circle.place === 0 ? root.edge : 4
            anchors.verticalCenter: parent.verticalCenter
            width: root.circleSize
            height: width
            radius: width / 2
            color: !lit ? Theme.mix(Theme.windowBg, Theme.label, 0.2) : circle.down ? Theme.mix(circle.fill, "#000000", 0.25) : circle.fill
            border.width: 1
            border.color: Qt.rgba(0, 0, 0, 0.14)
            Behavior on color { enabled: !circle.down; SFade {} }

            Canvas { // Drawn, not from the icon font: a letter doesn't sit in the middle of the circle
                anchors.fill: parent
                visible: circle.enabled && (groupHover.hovered || circle.visualFocus)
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
            FocusRing {
                shown: circle.visualFocus
            }
        }
    }

    Circle {
        place: 0
        kind: "close"
        fill: Theme.red
        Accessible.name: Translation.tr("Close window")
        onClicked: root.closeRequested()
    }
    Circle {
        visible: !root.closeOnly
        place: 1
        kind: "minimize"
        fill: Theme.yellow
        Accessible.name: Translation.tr("Minimize window")
        onClicked: root.minimizeRequested()
    }
    Circle {
        visible: !root.closeOnly
        enabled: root.resizable
        place: 2
        kind: "zoom"
        fill: Theme.green
        Accessible.name: Translation.tr("Maximize window")
        onClicked: root.zoomRequested()
    }
}
