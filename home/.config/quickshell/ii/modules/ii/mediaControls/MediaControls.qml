pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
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
    property list<real> visualizerPoints: []

    // Where the hovered item was when the popup opened, so it stays put when the title changes
    property var peekScreen: null
    property real peekCenter: -1
    readonly property real center: peekCenter >= 0 ? peekCenter : GlobalStates.mediaControlsCenter
    readonly property HoverPeek peek: GlobalStates.mediaControlsPeek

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

    Process {
        id: cavaProc
        running: mediaControlsLoader.active && !Appearance.apple // Only the Material card has a visualizer
        onRunningChanged: {
            if (!cavaProc.running) {
                root.visualizerPoints = [];
            }
        }
        command: ["cava", "-p", `${FileUtils.trimFileProtocol(Directories.scriptPath)}/cava/raw_output_config.txt`]
        stdout: SplitParser {
            onRead: data => {
                // Parse `;`-separated values into the visualizerPoints array
                let points = data.split(";").map(p => parseFloat(p.trim())).filter(p => !isNaN(p));
                root.visualizerPoints = points;
            }
        }
    }

    Loader {
        id: mediaControlsLoader
        active: GlobalStates.mediaControlsOpen
        onActiveChanged: {
            if (mediaControlsLoader.active) return;
            root.peekScreen = null;
            root.peekCenter = -1;
        }

        sourceComponent: PanelWindow {
            id: panelWindow
            visible: true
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
                item: playerColumnLayout
            }

            readonly property bool peeking: root.peek.active
            function updateGrab() {
                GlobalFocusGrab.update(panelWindow, GlobalStates.mediaControlsOpen, peeking);
            }
            onPeekingChanged: updateGrab()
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
                    delegate: Loader {
                        id: playerLoader
                        required property MprisPlayer modelData
                        Layout.preferredWidth: root.widgetWidth
                        Layout.preferredHeight: root.widgetHeight
                        sourceComponent: Appearance.apple ? applePlayer : materialPlayer

                        Component {
                            id: applePlayer
                            ApplePlayerControl {
                                player: playerLoader.modelData
                                radius: root.popupRounding
                            }
                        }
                        Component {
                            id: materialPlayer
                            PlayerControl {
                                player: playerLoader.modelData
                                visualizerPoints: root.visualizerPoints
                                radius: root.popupRounding
                            }
                        }
                    }
                }

                Item {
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
                    }

                    Rectangle {
                        id: placeholderBackground
                        anchors.centerIn: parent
                        color: Appearance.glass.mediaControls.color
                        radius: root.popupRounding
                        border.width: Appearance.apple ? 1 : 0
                        border.color: Appearance.colors.colLayer0Border

                        GlassRim {}

                        property real padding: 20
                        implicitWidth: placeholderLayout.implicitWidth + padding * 2
                        implicitHeight: placeholderLayout.implicitHeight + padding * 2

                        ColumnLayout {
                            id: placeholderLayout
                            anchors.centerIn: parent

                            StyledText {
                                Layout.alignment: Appearance.apple ? Qt.AlignHCenter : Qt.AlignLeft
                                text: Translation.tr("No active player")
                                font.pixelSize: Appearance.apple ? Appearance.font.pixelSize.normal : Appearance.font.pixelSize.large
                                font.variableAxes: Appearance.apple ? Appearance.font.variableAxes.title : Appearance.font.variableAxes.main
                            }
                            StyledText {
                                color: Appearance.colors.colSubtext
                                text: Translation.tr("Make sure your player has MPRIS support\nor try turning off duplicate player filtering")
                                horizontalAlignment: Appearance.apple ? Text.AlignHCenter : Text.AlignLeft
                                font.pixelSize: Appearance.apple ? Appearance.font.pixelSize.smallie : Appearance.font.pixelSize.small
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
