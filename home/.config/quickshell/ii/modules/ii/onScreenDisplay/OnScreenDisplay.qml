import qs
import qs.services
import qs.modules.common
import qs.kit
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    property string protectionMessage: ""
    property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)

    property string currentIndicator: "volume"
    property var indicators: [
        {
            id: "volume",
            sourceUrl: "indicators/VolumeIndicator.qml"
        },
        {
            id: "brightness",
            sourceUrl: "indicators/BrightnessIndicator.qml"
        },
        {
            id: "gamma",
            sourceUrl: "indicators/GammaIndicator.qml"
        },
    ]

    // Volume, brightness and gamma as they were last seen here: the knob starts from there
    property var known: ({})
    property real before: 0
    property bool lingers: false // The window is needed until the plate is gone
    onLingersChanged: if (!lingers) protectionMessage = ""
    property bool held: false // The knob, by the pointer
    onHeldChanged: if (held) osdTimeout.stop(); else if (GlobalStates.osdVolumeOpen) osdTimeout.restart()
    function level(indicator: string): real {
        return indicator === "volume" ? Audio.value : indicator === "gamma" ? Hyprsunset.gamma / 100 : Brightness.getMonitorForScreen(focusedScreen)?.brightness ?? 0;
    }
    function show(indicator: string): void {
        const now = level(indicator);
        before = known[indicator] ?? now;
        known[indicator] = now;
        currentIndicator = indicator;
        triggerOsd();
    }

    function triggerOsd() {
        GlobalStates.osdVolumeOpen = true;
        if (!held) osdTimeout.restart();
    }

    Timer {
        id: osdTimeout
        interval: Config.options.osd.timeout
        repeat: false
        running: false
        onTriggered: {
            GlobalStates.osdVolumeOpen = false;
            if (!root.lingers) root.protectionMessage = "";
        }
    }
    Connections {
        target: Audio
        function onReadyChanged(): void { if (Audio.ready) root.known.volume = Audio.value; }
    }

    Connections {
        target: Brightness
        function onBrightnessChanged() {
            root.protectionMessage = "";
            root.show("brightness");
        }
    }

    Connections {
        target: Hyprsunset
        function onGammaChangeAttempt() {
            root.protectionMessage = "";
            root.show("gamma");
        }
    }

    Connections {
        // Listen to volume changes
        target: Audio.sink?.audio ?? null
        function onVolumeChanged() {
            if (!Audio.ready)
                return;
            root.show("volume");
        }
        function onMutedChanged() {
            if (!Audio.ready)
                return;
            root.show("volume");
        }
    }

    Connections {
        // Listen to protection triggers
        target: Audio
        function onSinkProtectionTriggered(reason) {
            root.protectionMessage = reason;
            root.show("volume");
        }
    }

    Loader {
        id: osdLoader
        active: GlobalStates.osdVolumeOpen || root.lingers
        onActiveChanged: if (!active) root.held = false

        sourceComponent: PanelWindow {
            id: osdRoot
            color: "transparent"
            readonly property var bar: Config.options.bar
            readonly property bool upright: Config.options.osd.position === "left" // At the top left
            readonly property var motion: Config.options.appearance.apple.motion
            readonly property string style: motion.osdStyle === "general" ? motion.panelStyle : motion.osdStyle
            // Between the window and the edge of the screen lies the bar. When it is not there the drop comes from the edge itself
            readonly property real strip: !upright ? Appearance.sizes.barHeight : bar.vertical && !bar.bottom ? Appearance.sizes.verticalBarWidth : 0
            readonly property bool covered: (upright || !bar.vertical && !(bar.bottom && Config.options.dock.enable)) && !bar.autoHide.enable && !(Hyprland.monitorFor(screen)?.activeWorkspace?.hasFullscreen ?? false)
            readonly property real reach: flow.on && !covered ? strip : 0

            Connections {
                target: root
                function onFocusedScreenChanged() {
                    osdRoot.screen = root.focusedScreen;
                }
            }

            // Hyprland slides a window at the top upwards. The upright one belongs to the left edge, see rules.lua
            WlrLayershell.namespace: osdRoot.upright && ["auto", "slide"].includes(osdRoot.style) && !Config.options.appearance.apple.reduceMotion ? "quickshell:onScreenDisplayLeft" : "quickshell:onScreenDisplay"
            WlrLayershell.layer: WlrLayer.Overlay
            anchors {
                top: osdRoot.upright || !osdRoot.bar.bottom
                bottom: !osdRoot.upright && osdRoot.bar.bottom
                left: osdRoot.upright
            }
            mask: Region {
                item: flow.leaving ? null : contentColumnLayout
            }

            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            margins {
                top: osdRoot.upright && (osdRoot.bar.vertical || osdRoot.bar.bottom) ? 0 : Appearance.sizes.barHeight - (osdRoot.upright ? 0 : osdRoot.reach)
                left: osdRoot.upright ? osdRoot.strip - osdRoot.reach : 0
                bottom: Appearance.sizes.barHeight - (osdRoot.upright ? 0 : osdRoot.reach)
            }

            implicitWidth: columnLayout.implicitWidth
            implicitHeight: columnLayout.implicitHeight
            visible: osdLoader.active

            ColumnLayout {
                id: columnLayout
                anchors.horizontalCenter: parent.horizontalCenter

                Item {
                    id: osdValuesWrapper
                    // Extra space for shadow
                    implicitHeight: contentColumnLayout.implicitHeight + (osdRoot.upright ? 0 : osdRoot.reach)
                    implicitWidth: contentColumnLayout.implicitWidth + (osdRoot.upright ? osdRoot.reach : 0)
                    clip: true

                    HoverHandler { // It stays for a pointer that moves over it, not for one that only rests there
                        property point last: Qt.point(-1, -1)
                        onPointChanged: { // Also comes without a movement, when something under the pointer moves
                            const at = point.scenePosition, moved = last.x >= 0 && (at.x !== last.x || at.y !== last.y);
                            last = hovered ? at : Qt.point(-1, -1);
                            if (hovered && moved && !root.held) osdTimeout.restart();
                        }
                    }

                    Item { // Where the plate is, also while one indicator takes the place of another
                        id: place
                        readonly property real margin: Appearance.sizes.elevationMargin
                        x: contentColumnLayout.x + osdIndicatorLoader.x + margin
                        y: contentColumnLayout.y + osdIndicatorLoader.y + margin
                        width: osdIndicatorLoader.width - 2 * margin
                        height: osdIndicatorLoader.height - 2 * margin
                    }
                    PanelFlow {
                        id: flow
                        target: place
                        kind: "osd"
                        shown: GlobalStates.osdVolumeOpen
                        color: Appearance.glass.osd.color
                        radius: osdRoot.upright ? place.width / 2 : Theme.radius.window
                        edge: osdRoot.upright ? "left" : osdRoot.bar.bottom ? "bottom" : "top"
                        gap: edge === "left" ? place.x : edge === "top" ? place.y : osdValuesWrapper.height - place.y - place.height
                        depth: place.margin / 2 // The window ends there
                        onHeldChanged: root.lingers = held
                        Component.onDestruction: root.lingers = false
                    }

                    Grid { // The message is below the plate, or beside the upright one
                        id: contentColumnLayout
                        anchors {
                            top: parent.top
                            left: parent.left
                            topMargin: osdRoot.upright || osdRoot.bar.bottom ? 0 : osdRoot.reach
                            leftMargin: osdRoot.upright ? osdRoot.reach : 0
                        }
                        columns: osdRoot.upright ? 2 : 1
                        horizontalItemAlignment: Grid.AlignHCenter
                        verticalItemAlignment: Grid.AlignVCenter

                        Loader {
                            id: osdIndicatorLoader
                            source: root.indicators.find(i => i.id === root.currentIndicator)?.sourceUrl
                            onLoaded: {
                                item.upright = Qt.binding(() => osdRoot.upright);
                                item.flow = flow;
                                item.begin(root.before);
                            }
                            Binding { target: root; property: "held"; value: osdIndicatorLoader.item?.held ?? false }
                        }

                        Item {
                            visible: root.protectionMessage !== ""
                            opacity: flow.contentOpacity
                            implicitHeight: warning.height + Appearance.sizes.elevationMargin
                            implicitWidth: warning.width + Appearance.sizes.elevationMargin * 2

                            StyledRectangularShadow { target: warning }
                            Rectangle {
                                id: warning
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 260
                                height: message.implicitHeight + 20
                                radius: Theme.radius.window
                                color: Theme.destructive
                                Accessible.role: Accessible.AlertMessage
                                Accessible.name: message.text
                                SIcon {
                                    x: 14
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: "dangerous"
                                    filled: true
                                    size: 22
                                    color: message.color
                                }
                                SText {
                                    id: message
                                    x: 48
                                    y: 10
                                    width: parent.width - x - 14
                                    wrapMode: Text.Wrap
                                    color: Theme.onColor(warning.color)
                                    text: root.protectionMessage
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "osdVolume"

        function trigger() {
            root.show(root.currentIndicator);
        }

        function hide() {
            GlobalStates.osdVolumeOpen = false;
        }

        function toggle() {
            GlobalStates.osdVolumeOpen = !GlobalStates.osdVolumeOpen;
        }
    }
    GlobalShortcut {
        name: "osdVolumeTrigger"
        description: "Triggers volume OSD on press"

        onPressed: {
            root.show(root.currentIndicator);
        }
    }
    GlobalShortcut {
        name: "osdVolumeHide"
        description: "Hides volume OSD on press"

        onPressed: {
            GlobalStates.osdVolumeOpen = false;
        }
    }
}
