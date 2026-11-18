import QtQuick
import qs.kit
import qs.modules.common

/**
 * The style "flow" of a panel: a drop of glass comes out of its button, becomes the panel, and goes back when it closes.
 * It draws the glass instead of the panel, while Hyprland blurs what is behind. With any other style it does nothing.
 *
 *   PanelFlow {                     // A sibling of the panel, before it
 *       id: flow
 *       target: background          // The panel. Its place and size are the ones in the end, never animated by the owner
 *       kind: "sidebar"             // `sidebarStyle` in Config.options.appearance.apple.motion
 *       shown: GlobalStates.fooOpen
 *       color: Appearance.glass.foo.color
 *       edge: "top"; at: x          // The button is behind this edge, with its middle at `at`. Or edge: "middle", or spot: Qt.rect(…)
 *   }
 *   Rectangle {
 *       id: background
 *       color: flow.on ? "transparent" : Appearance.glass.foo.color     // The border goes too, and StyledRectangularShadow is hidden
 *       layer.enabled: flow.moving; layer.smooth: true
 *       opacity: flow.contentOpacity; transform: flow.contentTransform  // Rim and content come in with it
 *   }
 * The window stays until the drop is back: visible: GlobalStates.fooOpen || flow.held. While `leaving` it takes no clicks and no keys.
 * A Loader that makes the window must not read `held` in its `active`, that is a loop: let onHeldChanged set a property of the owner.
 */
Item {
    id: root
    required property Item target
    required property string kind
    property bool shown: false
    property color color: "transparent"
    property real radius: target?.radius ?? 0
    property bool opaque: false // Lies on the content of its own window
    property string edge: "top" // top, bottom, left, right, middle
    property real at: -1 // In the coordinates of this item, along the edge. -1: the middle of the panel
    property real gap: Appearance.sizes.hyprlandGapsOut // From the panel to the end of the window. What is behind it is not seen: the button begins there
    property size button: Qt.size(40, 24)
    property real buttonRadius: Math.min(spot.width, spot.height) / 2
    property rect spot: { // Where the drop comes from
        const t = target, w = button.width, h = button.height;
        if (!t) return Qt.rect(0, 0, 0, 0);
        const x = (at >= 0 && (edge === "top" || edge === "bottom") ? at : t.x + t.width / 2) - w / 2;
        const y = (at >= 0 && (edge === "left" || edge === "right") ? at : t.y + t.height / 2) - h / 2;
        return edge === "top" ? Qt.rect(x, t.y - gap - h, w, h) : edge === "bottom" ? Qt.rect(x, t.y + t.height + gap, w, h)
            : edge === "left" ? Qt.rect(t.x - gap - w, y, w, h) : edge === "right" ? Qt.rect(t.x + t.width + gap, y, w, h) : Qt.rect(x, y, w, h);
    }
    property bool rides: false // The panel animates its size itself once its content is seen
    property real depth: 22 // Of the shadow
    property real dampingFraction: 0.88 // A large panel must not swing over the edge of the screen

    readonly property var motion: Config.options.appearance.apple.motion
    readonly property string own: motion[kind + "Style"] ?? "general"
    readonly property bool on: (own === "general" ? motion.panelStyle : own) === "flow" && motion.windowAnimations && !Theme.reduceMotion
    readonly property bool held: on && (shown || (morph.item?.active ?? false))
    readonly property bool leaving: held && !shown
    readonly property bool moving: on && (morph.item?.running ?? false) // For layer.enabled of the panel: then its content is drawn once, not in every frame
    readonly property real contentOpacity: on ? morph.item?.contentOpacity ?? 0 : 1
    readonly property rect body: morph.item?.body ?? Qt.rect(0, 0, 0, 0) // The present outline, for another drop that hangs from this one
    readonly property Matrix4x4 contentTransform: Matrix4x4 { matrix: root.on && morph.item ? morph.item.contentTransform.matrix : Qt.matrix4x4() }

    x: 0; y: 0
    width: parent?.width ?? 0
    height: parent?.height ?? 0

    property bool ready: false // The window is there and the panel has its size
    onHeldChanged: if (!held) ready = false
    FrameAnimation {
        running: root.on && root.shown && !root.ready
        onTriggered: if (currentFrame > 0 && root.target && root.target.width > 1 && root.target.height > 1) root.ready = true
    }
    Loader {
        id: morph
        active: root.on
        anchors.fill: parent
        sourceComponent: SGlassMorph {
            shown: root.shown && root.ready
            sourceRect: root.spot
            sourceRadius: root.buttonRadius
            panel: root.target ? Qt.rect(root.target.x, root.target.y, root.target.width, root.target.height) : Qt.rect(0, 0, 0, 0)
            radius: root.radius
            backdrop: null
            opaque: root.opaque
            rides: root.rides
            plain: Qt.alpha(root.color, 1)
            fill: root.color.a
            depth: Appearance.shadowsEnabled ? root.depth : 1
            response: 0.36 * 100 / Math.max(10, root.motion.windowSpeed)
            dampingFraction: root.dampingFraction
        }
    }
}
