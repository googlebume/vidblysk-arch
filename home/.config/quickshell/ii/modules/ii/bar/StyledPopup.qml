import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit
import QtQuick
import Quickshell
import Quickshell.Wayland

LazyLoader {
    id: root

    property Item hoverTarget
    default property Item contentItem
    property real popupBackgroundMargin: 0
    property bool dismissable: false // A click elsewhere sends GlobalFocusGrab.dismissed()

    property bool wanted: hoverTarget && hoverTarget.containsMouse && !GlobalStates.popupOpen // A hint, not over a popup. Owners set this one, not `active`
    property bool lingers: false // Flows back into the button
    active: wanted || lingers
    onWantedChanged: if (!wanted && lingers) StyledPopupLeaving.take(root)

    component: PanelWindow {
        id: popupWindow
        color: "transparent"

        anchors.left: !Config.options.bar.vertical || (Config.options.bar.vertical && !Config.options.bar.bottom)
        anchors.right: Config.options.bar.vertical && Config.options.bar.bottom
        anchors.top: Config.options.bar.vertical || (!Config.options.bar.vertical && !Config.options.bar.bottom)
        anchors.bottom: !Config.options.bar.vertical && Config.options.bar.bottom

        implicitWidth: popupBackground.implicitWidth + Appearance.sizes.elevationMargin * 2 + root.popupBackgroundMargin
        implicitHeight: popupBackground.implicitHeight + Appearance.sizes.elevationMargin * 2 + root.popupBackgroundMargin

        mask: Region {
            item: root.wanted ? place : null
        }

        readonly property bool wanted: root.wanted
        onWantedChanged: if (!wanted) GlobalFocusGrab.removeDismissable(popupWindow); else if (root.dismissable) GlobalFocusGrab.addDismissable(popupWindow)
        Component.onCompleted: if (root.dismissable) GlobalFocusGrab.addDismissable(popupWindow)
        Component.onDestruction: {
            GlobalFocusGrab.removeDismissable(popupWindow);
            if (root.item === popupWindow) root.lingers = false; // Not when the next one is there already
        }

        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        margins {
            left: {
                if (!Config.options.bar.vertical) {
                    const x = root.QsWindow?.mapFromItem(
                        root.hoverTarget, 
                        (root.hoverTarget.width - popupBackground.implicitWidth) / 2, 0
                    ).x;
                    // Centered under the item, but never past the screen edge
                    return Math.max(0, Math.min(x - Appearance.sizes.elevationMargin, (popupWindow.screen?.width ?? Infinity) - popupWindow.implicitWidth));
                }
                return Appearance.sizes.verticalBarWidth
            }
            top: {
                if (!Config.options.bar.vertical) return Appearance.sizes.barHeight;
                return root.QsWindow?.mapFromItem(
                    root.hoverTarget, 
                    (root.hoverTarget.height - popupBackground.implicitHeight) / 2, 0
                ).y;
            }
            right: Appearance.sizes.verticalBarWidth
            bottom: Appearance.sizes.barHeight
        }
        WlrLayershell.namespace: "quickshell:popup"
        WlrLayershell.layer: WlrLayer.Overlay

        StyledRectangularShadow {
            target: popupBackground
            visible: !flow.on
        }
        PanelFlow {
            id: flow
            readonly property bool vertical: Config.options.bar.vertical
            target: popupBackground
            kind: "popup"
            depth: Appearance.sizes.elevationMargin / 2 // Or the window would cut the shadow
            shown: root.wanted
            onHeldChanged: root.lingers = held
            color: Appearance.glass.barPopups.color
            gap: Appearance.sizes.elevationMargin
            edge: vertical ? (popupWindow.anchors.right ? "right" : "left") : popupWindow.anchors.bottom ? "bottom" : "top"
            at: {
                const middle = root.QsWindow?.mapFromItem(root.hoverTarget, root.hoverTarget.width / 2, root.hoverTarget.height / 2);
                return !middle ? -1 : vertical ? middle.y - popupWindow.margins.top : middle.x - popupWindow.margins.left;
            }
        }
        Item { // For the mask, which would see the background as small as it is on its way
            id: place
            anchors.fill: popupBackground
        }

        Rectangle {
            id: popupBackground
            readonly property real margin: 14
            anchors {
                fill: parent
                leftMargin: Appearance.sizes.elevationMargin + root.popupBackgroundMargin * (!popupWindow.anchors.left)
                rightMargin: Appearance.sizes.elevationMargin + root.popupBackgroundMargin * (!popupWindow.anchors.right)
                topMargin: Appearance.sizes.elevationMargin + root.popupBackgroundMargin * (!popupWindow.anchors.top)
                bottomMargin: Appearance.sizes.elevationMargin + root.popupBackgroundMargin * (!popupWindow.anchors.bottom)
            }
            implicitWidth: root.contentItem.implicitWidth + margin * 2
            implicitHeight: root.contentItem.implicitHeight + margin * 2
            color: flow.on ? "transparent" : Appearance.glass.barPopups.color
            opacity: flow.contentOpacity
            transform: flow.contentTransform
            radius: Theme.radius.popup
            children: [root.contentItem, popupRim]

            border.width: flow.on ? 0 : 1
            border.color: Appearance.colors.colLayer0Border
        }
        GlassRim {
            id: popupRim
        }
    }
}
