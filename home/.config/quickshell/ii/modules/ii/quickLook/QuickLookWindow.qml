pragma ComponentBehavior: Bound
import qs
import qs.kit
import qs.services
import QtQuick
import Quickshell
import Quickshell.Wayland

/** Over the whole screen: the picture grows from where it was and goes back there. */
PanelWindow {
    id: root
    readonly property var shown: QuickLook.shown
    property bool erased: false // It has nowhere to go back
    property real rest: 1
    NumberAnimation { id: vanishing; target: root; property: "rest"; to: 0; duration: Theme.duration(180); onFinished: { QuickLook.landed = true; QuickLook.shown = null; } }

    color: "transparent"
    WlrLayershell.namespace: "quickshell:screenshot"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: GlobalStates.regionSelectorOpen ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive // A snip of it needs its own Escape
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }

    // The kit pulls the whole panel even while the zoomed picture in it is being moved. Its gesture has a switch, only no name outside
    property bool zoomed: false
    property SDragGesture pull: null
    function findPull(): void {
        for (let i = 0; i < stage.children.length; i++) {
            const part = stage.children[i];
            for (let j = 0; j < part.children.length; j++) if (part.children[j] instanceof SDragGesture) pull = part.children[j];
        }
    }
    Binding { target: root.pull; when: root.pull !== null; property: "allowed"; value: !root.zoomed }

    // The picker of wallpapers holds a grab, and it would take a click here for a click outside
    Component.onCompleted: GlobalFocusGrab.addPersistent(root)
    Component.onDestruction: GlobalFocusGrab.removePersistent(root)

    Item { // Where it grows from
        id: origin
        readonly property var rect: root.shown?.rect ?? null
        x: rect?.x ?? root.width * 0.06; y: rect?.y ?? root.height * 0.06
        width: rect?.width ?? root.width * 0.88; height: rect?.height ?? root.height * 0.88
    }
    SMatchedGeometry {
        id: stage
        anchors.fill: parent
        source: origin
        inset: Math.round(Math.min(width, height) * 0.05)
        sourceRadius: root.shown?.radius || openRadius
        openRadius: Theme.radius.sheet
        color: Theme.windowBg
        compact: Image {
            asynchronous: true
            cache: false
            source: QuickLook.urlOf(root.shown?.path ?? "")
            sourceSize: Qt.size(480, 480)
            fillMode: Image.PreserveAspectFit
        }
        detail: QuickLookView {
            shown: root.shown
            onZoomedChanged: root.zoomed = zoomed
            onClosed: QuickLook.close()
            onErased: { root.erased = true; QuickLook.close(); vanishing.start(); }
        }
        // Out of nothing or into nothing: it only fades
        opacity: root.erased ? root.rest : origin.rect ? 1 : Math.max(0, Math.min(1, progress * 1.5))

        Component.onCompleted: {
            root.findPull();
            open = GlobalStates.quickLookOpen; // After the first layout, or it would not grow
        }
        onOpenChanged: if (!open) QuickLook.close() // Also thrown away with the pointer
        onProgressChanged: if (!GlobalStates.quickLookOpen && progress < 0.04) QuickLook.landed = true
        onClosed: { QuickLook.landed = true; gone.start(); }
    }
    Connections { // Not a binding: the pointer sets `open` too
        target: GlobalStates
        function onQuickLookOpenChanged(): void { if (!root.erased) stage.open = GlobalStates.quickLookOpen; }
    }
    Timer { id: gone; interval: 40; onTriggered: if (!GlobalStates.quickLookOpen) QuickLook.shown = null; } // The small picture is there by now
}
