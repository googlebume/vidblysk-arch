pragma ComponentBehavior: Bound
import qs
import qs.kit
import qs.services
import qs.modules.common
import qs.modules.ii.wallpaperSelector
import QtQuick
import Quickshell
import Quickshell.Wayland

/** The small picture after a snip. A click opens it, a push to the right puts it away, any other pull carries the file to another program. */
PanelWindow {
    id: root
    readonly property var snip: QuickLook.snip
    readonly property real pad: 16 // To the edges of the screen
    readonly property real halo: 28 // Room for the shadow
    readonly property bool resting: !under && !push.touching && !carry.held && QuickLook.landed
    readonly property bool under: known && (card.hovered || close.hovered)
    property bool known: true // After the quick look has covered it Qt still believes that the pointer is here, until it moves
    property bool leaving: false

    color: "transparent"
    WlrLayershell.namespace: "quickshell:screenshot" // Has a rule without animation: a new snip must not catch it fading
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusiveZone: 0 // Above the Dock when it keeps a place for itself
    anchors { right: true; bottom: true }
    implicitWidth: 232 + pad + halo
    implicitHeight: 152 + pad + halo
    mask: Region { item: QuickLook.landed && !root.leaving ? card : null }

    function openLook(): void {
        if (!snip || leaving) return;
        const free = HyprlandData.monitors.find(m => m.name === screen.name)?.reserved ?? [0, 0, 0, 0];
        QuickLook.openSnip(Qt.rect(screen.width - free[2] - width + card.x, screen.height - free[3] - height + card.y, card.width, card.height), face.radius);
    }
    function leave(speed: real): void {
        leaving = true;
        slide.animateTo(width - card.x + halo, Math.max(0, speed));
    }
    function enter(): void {
        leaving = false;
        current = snip.path;
        life.left = 5000;
        slide.jump(Theme.reduceMotion ? 0 : width);
        slide.target = 0;
        shade.restart();
        if (resting) life.restart(); // Otherwise it starts when the pointer goes away
    }
    property string current
    onSnipChanged: if (snip && snip.path !== current) enter() // Not for one that has just been saved

    SSpringValue {
        id: slide
        response: 0.42
        dampingFraction: 0.86
        epsilon: 0.4
        onSettled: if (root.leaving) QuickLook.snip = null
    }
    Timer {
        id: life
        property real left: 5000
        property real since: 0
        interval: Math.max(1, left)
        onRunningChanged: if (running) since = Date.now()
        onTriggered: root.leave(0)
    }
    Connections {
        target: QuickLook
        function onLandedChanged(): void { if (!QuickLook.landed) root.known = false; }
    }
    onRestingChanged: {
        if (resting) {
            life.left = Math.max(1500, life.left); // Not away from under the hand
            life.start();
        } else if (life.running) {
            life.left -= Date.now() - life.since;
            life.stop();
        }
    }

    SControl {
        id: card
        // As the picture is, but never too thin to hit
        readonly property real part: Math.min(232 / Math.max(1, root.snip?.width ?? 1), 152 / Math.max(1, root.snip?.height ?? 1), 1)
        width: Math.max(72, Math.round((root.snip?.width ?? 1) * part))
        height: Math.max(48, Math.round((root.snip?.height ?? 1) * part))
        x: root.width - width - root.pad + slide.value
        y: root.height - height - root.pad
        focusable: false
        label: Translation.tr("Screenshot. Click to open, drag it to another program")
        opacity: QuickLook.landed ? 1 : 0
        scale: down && !push.pulled && !Theme.reduceMotion ? 0.97 : 1
        Behavior on scale { SSpring { response: 0.25 } }
        onPressPointChanged: root.known = true
        onClicked: if (!push.pulled) root.openLook()

        NumberAnimation { id: shade; target: carry; property: "opacity"; from: Theme.reduceMotion ? 0 : 1; to: 1; duration: Theme.duration(160) }
        SShadow { anchors.fill: parent; radius: face.radius; blur: 22; offset: Qt.point(0, 6); color: Theme.shadow }
        SDraggable {
            id: carry
            property bool held: false // The system has it
            // Not begin() of the kit: its startDrag() is refused, Qt wants Drag.active for that. And the picture is taken
            // at the press already, or a quick hand could let go before the drag has started
            function prepare(): void { grabToImage(shot => Drag.imageSource = shot.url); }
            function carryAway(): void {
                held = QuickLook.carrying = true;
                Drag.hotSpot = push.startLocation;
                Drag.active = true; // Returns after the drop
                held = false;
                life.left = 3000;
                Qt.callLater(() => { // The release went to the system, the handlers still wait for it
                    push.enabled = false;
                    push.enabled = true;
                    QuickLook.carrying = false;
                });
            }
            anchors.fill: parent
            external: true
            draggable: false // `push` decides whose the pull is
            url: QuickLook.urlOf(root.snip?.file ?? "")
            // The url type shows a decoded link, and a name with a space or Cyrillic letters would not arrive
            Drag.mimeData: ({ "text/uri-list": QuickLook.urlOf(root.snip?.file ?? "") + "\r\n", "text/plain": root.snip?.file ?? "" })
            // The file stays: the other program may read it later. Some take it and still say "cancel", then the clock goes on
            onDragEnded: operation => { if (operation !== "cancel") root.leave(0); }
            SnipFace {
                id: face
                anchors.fill: parent
                opacity: carry.held ? 0.35 : 1
                path: root.snip?.path ?? ""
                onBroken: QuickLook.snip = null
            }
        }
    }
    SDragGesture {
        id: push
        property bool pulled: false
        parent: card
        minimumDistance: 6
        cursorShape: Qt.PointingHandCursor
        onBegan: { pulled = false; carry.prepare(); }
        onStarted: {
            pulled = true;
            aside = translation.x > Math.abs(translation.y);
            if (aside) return;
            carry.carryAway();
        }
        property bool aside: false // Not a drag of the file
        onChanged: if (aside) slide.track(translation.x > 0 ? translation.x : translation.x * 0.2)
        onEnded: {
            if (!aside) return;
            if (slide.value + Math.max(0, velocity.x) * 0.15 > card.width * 0.35) root.leave(velocity.x);
            else slide.animateTo(0, velocity.x);
        }
    }
    WheelHandler { // Two fingers to the right on a touchpad
        parent: card
        orientation: Qt.Horizontal
        acceptedDevices: PointerDevice.TouchPad
        property real way: 0
        onWheel: event => {
            way = event.phase === Qt.ScrollBegin ? 0 : way + event.pixelDelta.x * (event.inverted ? 1 : -1);
            if (Math.abs(way) > 60 && !root.leaving) root.leave(0);
        }
    }
    SButton {
        id: close
        parent: card
        x: 6; y: 6
        z: 2
        controlSize: "small"
        borderShape: "circle"
        icon: "close"
        label: Translation.tr("Close")
        focusable: false
        reach: 3
        visible: opacity > 0
        opacity: root.under && !carry.held ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
        onTriggered: root.leave(0)
        Rectangle { anchors.fill: parent; z: -2; radius: height / 2; color: Theme.raisedBg; border.width: 1; border.color: Theme.controlBorder }
    }
}
