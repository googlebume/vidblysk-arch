pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.kit
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    property bool visible: false
    readonly property MprisPlayer activePlayer: MprisController.activePlayer
    readonly property var realPlayers: MprisController.players
    readonly property var meaningfulPlayers: filterDuplicatePlayers(realPlayers)
    readonly property real osdWidth: Appearance.sizes.osdWidth
    readonly property real widgetWidth: Appearance.sizes.mediaControlsWidth
    readonly property real widgetHeight: Appearance.sizes.mediaControlsHeight
    property real popupRounding: Appearance.rounding.screenRounding - Appearance.sizes.hyprlandGapsOut + 1

    // Where the hovered item was when the popup opened, so it stays put when the title changes
    property var peekScreen: null
    property real peekCenter: -1
    readonly property real center: peekCenter >= 0 ? peekCenter : GlobalStates.mediaControlsCenter
    readonly property HoverPeek peek: GlobalStates.mediaControlsPeek
    property int flowing: 0 // Cards that are not back in the button. The window stays for them

    component Flowing: QtObject { // One of them. Its card may go at any time, together with its player
        property bool held: false
        property bool counted: false
        function count(on: bool): void {
            if (on === counted) return;
            counted = on;
            root.flowing += on ? 1 : -1;
        }
        onHeldChanged: count(held)
        Component.onDestruction: count(false)
    }

    Connections {
        target: root.peek
        function onTargetChanged() {
            if (!root.peek.active || !root.peek.target) return;
            root.peekScreen = root.peek.target.screen;
            root.peekCenter = root.peek.target.center;
        }
    }

    function filterDuplicatePlayers(players) {
        let filtered = [];
        let used = new Set();

        for (let i = 0; i < players.length; ++i) {
            if (used.has(i))
                continue;
            let p1 = players[i];
            let group = [i];

            // Find duplicates by trackTitle prefix
            for (let j = i + 1; j < players.length; ++j) {
                let p2 = players[j];
                if (p1.trackTitle && p2.trackTitle && (p1.trackTitle.includes(p2.trackTitle) || p2.trackTitle.includes(p1.trackTitle)) || (p1.position - p2.position <= 2 && p1.length - p2.length <= 2)) {
                    group.push(j);
                }
            }

            // Pick the one with non-empty trackArtUrl, or fallback to the first
            let chosenIdx = group.find(idx => players[idx].trackArtUrl && players[idx].trackArtUrl.length > 0);
            if (chosenIdx === undefined)
                chosenIdx = group[0];

            filtered.push(players[chosenIdx]);
            group.forEach(idx => used.add(idx));
        }
        return filtered;
    }

    Loader {
        id: mediaControlsLoader
        active: GlobalStates.mediaControlsOpen || root.flowing > 0
        onActiveChanged: {
            if (mediaControlsLoader.active) return;
            root.peekScreen = null;
            root.peekCenter = -1;
        }

        sourceComponent: PanelWindow {
            id: panelWindow
            visible: true
            readonly property bool open: GlobalStates.mediaControlsOpen
            screen: root.peekScreen // null: the compositor picks the focused one

            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            implicitWidth: root.widgetWidth
            implicitHeight: playerColumnLayout.implicitHeight
            color: "transparent"
            WlrLayershell.namespace: "quickshell:mediaControls"

            anchors {
                top: !Config.options.bar.bottom || Config.options.bar.vertical
                bottom: Config.options.bar.bottom && !Config.options.bar.vertical
                left: !(Config.options.bar.vertical && Config.options.bar.bottom)
                right: Config.options.bar.vertical && Config.options.bar.bottom
            }
            margins {
                top: Config.options.bar.vertical ? ((panelWindow.screen.height / 2) - widgetHeight * 1.5) : Appearance.sizes.barHeight
                bottom: Appearance.sizes.barHeight
                left: Config.options.bar.vertical ? Appearance.sizes.barHeight :
                    root.center >= 0 ? Math.max(0, Math.min(panelWindow.screen.width - widgetWidth, root.center - widgetWidth / 2)) : ((panelWindow.screen.width / 2) - (osdWidth / 2) - widgetWidth)
                right: Appearance.sizes.barHeight
            }

            mask: Region {
                item: panelWindow.open ? playerColumnLayout : null
            }

            readonly property rect spot: { // The button, behind the edge of the window
                const vertical = Config.options.bar.vertical, w = 40, h = 24;
                if (vertical) return Qt.rect(anchors.right ? width : -w, (height - h) / 2, w, h);
                return Qt.rect((root.center >= 0 ? root.center - margins.left : width / 2) - w / 2, anchors.bottom ? height : -h, w, h);
            }

            readonly property bool peeking: root.peek.active
            function updateGrab() {
                GlobalFocusGrab.update(panelWindow, GlobalStates.mediaControlsOpen, peeking);
            }
            onPeekingChanged: updateGrab()
            onOpenChanged: updateGrab()
            Component.onCompleted: updateGrab()
            Component.onDestruction: GlobalFocusGrab.update(panelWindow, false, false)
            Connections {
                target: GlobalFocusGrab
                function onDismissed() {
                    GlobalStates.mediaControlsOpen = false;
                }
            }

            ColumnLayout {
                id: playerColumnLayout
                anchors.fill: parent
                spacing: -Appearance.sizes.elevationMargin // Shadow overlap okay

                HoverHandler { // Stays hovered while a slider is dragged out of the popup
                    onHoveredChanged: root.peek.inPanel = hovered
                }

                Repeater {
                    model: ScriptModel {
                        values: root.meaningfulPlayers
                    }
                    delegate: ApplePlayerControl {
                        id: card
                        required property MprisPlayer modelData
                        player: modelData
                        Layout.preferredWidth: root.widgetWidth
                        Layout.preferredHeight: root.widgetHeight
                        radius: root.popupRounding
                        shown: panelWindow.open
                        spot: Qt.rect(panelWindow.spot.x - x, panelWindow.spot.y - y, panelWindow.spot.width, panelWindow.spot.height)
                        readonly property Flowing flowing: Flowing { held: card.flow.held }
                    }
                }

                Item {
                    id: placeholder
                    // No player placeholder
                    Layout.alignment: {
                        if (panelWindow.anchors.left)
                            return Qt.AlignLeft;
                        if (panelWindow.anchors.right)
                            return Qt.AlignRight;
                        return Qt.AlignHCenter;
                    }
                    Layout.leftMargin: Appearance.sizes.hyprlandGapsOut
                    Layout.rightMargin: Appearance.sizes.hyprlandGapsOut
                    visible: root.meaningfulPlayers.length === 0
                    implicitWidth: placeholderBackground.implicitWidth + Appearance.sizes.elevationMargin
                    implicitHeight: placeholderBackground.implicitHeight + Appearance.sizes.elevationMargin

                    StyledRectangularShadow {
                        target: placeholderBackground
                        visible: !flow.on
                    }
                    PanelFlow {
                        id: flow
                        target: placeholderBackground
                        kind: "player"
                        depth: Appearance.sizes.elevationMargin / 2 // Or the window would cut the shadow
                        shown: panelWindow.open && placeholder.visible
                        color: Appearance.glass.mediaControls.color
                        spot: Qt.rect(panelWindow.spot.x - placeholder.x, panelWindow.spot.y - placeholder.y, panelWindow.spot.width, panelWindow.spot.height)
                    }
                    readonly property Flowing flowing: Flowing { held: flow.held }

                    Rectangle {
                        id: placeholderBackground
                        anchors.centerIn: parent
                        color: flow.on ? "transparent" : Appearance.glass.mediaControls.color
                        opacity: flow.contentOpacity
                        transform: flow.contentTransform
                        radius: root.popupRounding
                        border.width: flow.on ? 0 : 1
                        border.color: Appearance.colors.colLayer0Border

                        GlassRim {}

                        property real padding: 20
                        implicitWidth: placeholderLayout.implicitWidth + padding * 2
                        implicitHeight: placeholderLayout.implicitHeight + padding * 2

                        ColumnLayout {
                            id: placeholderLayout
                            anchors.centerIn: parent

                            SIcon {
                                Layout.alignment: Qt.AlignHCenter
                                name: "music_off"
                                size: 34
                                color: Theme.label3
                            }
                            SText {
                                Layout.alignment: Qt.AlignHCenter
                                text: Translation.tr("Nothing is playing")
                                style: "headline"
                            }
                            SText {
                                Layout.alignment: Qt.AlignHCenter
                                horizontalAlignment: Text.AlignHCenter
                                level: "secondary"
                                text: Translation.tr("Make sure that the player supports MPRIS,\nor turn off the filter of duplicate players")
                            }
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "mediaControls"

        function toggle(): void {
            root.peek.click();
            if (GlobalStates.mediaControlsOpen)
                Notifications.timeoutAll();
        }

        function close(): void {
            GlobalStates.mediaControlsOpen = false;
        }

        function open(): void {
            root.peek.show();
            Notifications.timeoutAll();
        }
    }

    GlobalShortcut {
        name: "mediaControlsToggle"
        description: "Toggles media controls on press"

        onPressed: {
            root.peek.click();
        }
    }
    GlobalShortcut {
        name: "mediaControlsOpen"
        description: "Opens media controls on press"

        onPressed: {
            root.peek.show();
        }
    }
    GlobalShortcut {
        name: "mediaControlsClose"
        description: "Closes media controls on press"

        onPressed: {
            GlobalStates.mediaControlsOpen = false;
        }
    }
}
