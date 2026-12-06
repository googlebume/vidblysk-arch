pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

/**
 * Minimizes the active window into its icon in the dock and brings it back from there. The window itself only moves
 * to a hidden workspace (hypr/custom/windows.lua), its picture does the way.
 */
Scope {
    id: root
    property var flights: ({}) // By address, the ones on their way
    property var places: ({}) // By address, where a minimized window was on its monitor

    readonly property int time: Appearance.reduceMotion || !Appearance.appleOptions.motion.windowAnimations ? 0 : Appearance.duration(420)

    function hide(address: string): void {
        Hyprland.dispatch(`hl.dsp.window.move({ window = "address:${address}", workspace = "special:minimized", follow = false })`);
    }
    function focus(address: string): void {
        Hyprland.dispatch(`hl.dsp.focus({ window = "address:${address}" })`);
    }
    function toplevelOf(address: string): var {
        return ToplevelManager.toplevels.values.find(t => `0x${t.HyprlandToplevel?.address}` === address) ?? null;
    }
    function fly(address: string, place: rect, monitor: var, opening: bool): bool {
        const toplevel = toplevelOf(address);
        const screen = Quickshell.screens.find(s => s.name === monitor?.name);
        if (time <= 0 || !toplevel || !screen) return false;
        flights[address] = flight.createObject(root, { address, toplevel, screen, place, opening });
        return true;
    }

    function minimize(client: var): void {
        if (!client?.address || client.workspace.name === "special:minimized" || flights[client.address]) return;
        const monitor = Hyprland.monitors.values.find(m => m.id === client.monitor);
        const place = Qt.rect(client.at[0] - (monitor?.x ?? 0), client.at[1] - (monitor?.y ?? 0), client.size[0], client.size[1]);
        places[client.address] = place;
        if (!fly(client.address, place, monitor, false)) hide(client.address);
    }
    function open(address: string): void {
        if (flights[address]) flights[address].opening = true; // Turns around on the way
        else if (!places[address] || !fly(address, places[address], Hyprland.focusedMonitor, true)) focus(address);
    }

    GlobalShortcut {
        name: "windowMinimize"
        description: "Minimizes the active window into the dock"
        onPressed: activeWindow.running = true
    }
    Process { // Asked now, the known list of windows may be a moment behind
        id: activeWindow
        command: ["hyprctl", "activewindow", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.minimize(JSON.parse(text));
                } catch (e) {
                    console.warn("[Minimize] No active window:", e);
                }
            }
        }
    }
    Connections {
        target: WindowActions
        function onOpenRequested(address) { root.open(address); }
    }

    Component {
        id: flight
        PanelWindow {
            id: window
            required property string address
            required property var toplevel
            required property rect place
            required property bool opening
            property bool started: false
            property bool landed: false

            color: "transparent"
            WlrLayershell.namespace: "quickshell:minimize"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            mask: Region {}

            function finish(): void {
                delete root.flights[address];
                destroy();
            }
            function start(): void {
                if (started) return;
                started = true;
                path.restart();
            }
            onOpeningChanged: if (started && !landed) path.restart()

            ScreencopyView {
                id: picture
                // A tiled window gets another size while it is hidden
                readonly property var now: window.opening ? HyprlandData.windowByAddress[window.address]?.size : null
                Component.onCompleted: {
                    width = now?.[0] ?? window.place.width;
                    height = now?.[1] ?? window.place.height;
                }
                captureSource: window.toplevel
                onHasContentChanged: if (hasContent) shown.running = true
            }
            ShaderEffectSource {
                id: texture
                sourceItem: picture
                sourceRect: Qt.rect(0, 0, Math.min(picture.width, window.place.width), Math.min(picture.height, window.place.height))
                hideSource: true
                visible: false
            }
            ShaderEffect {
                id: genie
                visible: picture.hasContent
                anchors.fill: parent
                property var source: texture
                property real progress: window.opening ? 1 : 0
                property real radius: Math.min(16, window.place.height / 2) // As in hypr/custom/apple.lua
                property vector4d from: Qt.vector4d(window.place.x, window.place.y, window.place.width, window.place.height)
                property vector4d to: Qt.vector4d(0, 0, 0, 0)
                // Glass over the glass of the window itself would look darker, so until the start it is only being prepared
                opacity: !window.started ? 0.001 : Math.min(1, (1 - progress) / 0.1)
                mesh: GridMesh { resolution: Qt.size(12, 80) }
                vertexShader: Quickshell.shellPath("assets/shaders/genie.vert.qsb")
                fragmentShader: Quickshell.shellPath("assets/shaders/genie.frag.qsb")
                Component.onCompleted: {
                    progress = window.opening ? 1 : 0;
                    const spot = WindowActions.dockSpot(window.screen, window.toplevel.appId);
                    to = Qt.vector4d(spot.x, spot.y, spot.width, spot.height);
                }
            }
            FrameAnimation { // The picture has to be drawn once before the window leaves
                id: shown
                onTriggered: {
                    if (currentFrame === 3) window.start();
                    if (currentFrame < 5) return; // By now the picture covers the window
                    stop();
                    if (!window.opening) root.hide(window.address);
                }
            }
            Timer { // Nothing to show
                running: !window.started
                interval: 400
                onTriggered: {
                    if (window.opening) root.focus(window.address);
                    else root.hide(window.address);
                    window.finish();
                }
            }

            NumberAnimation {
                id: path
                target: genie
                property: "progress"
                to: window.opening ? 0 : 1
                duration: root.time * Math.abs(to - genie.progress)
                easing.type: Easing.InOutSine
                onFinished: {
                    window.landed = true;
                    if (!window.opening) return window.finish();
                    root.focus(window.address);
                    leave.start();
                }
            }
            Timer { // The real window fades in under the picture. The picture goes at once: half of it would show its blur over the window
                id: leave
                interval: 300
                onTriggered: window.finish()
            }
        }
    }
}
