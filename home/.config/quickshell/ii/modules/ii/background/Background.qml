pragma ComponentBehavior: Bound

import qs
import qs.services
import qs.modules.common
import qs.kit
import qs.modules.common.widgets
import qs.modules.common.widgets.widgetCanvas
import qs.modules.common.functions as CF
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

import qs.modules.ii.background.widgets
import qs.modules.ii.background.widgets.clock
import qs.modules.ii.background.widgets.desktop
import qs.modules.common.panels.lock
import qs.modules.ii.lock

Variants {
    id: root
    model: Quickshell.screens

    PanelWindow {
        id: bgRoot

        required property var modelData

        readonly property real realScale: devicePixelRatio
        onRealScaleChanged: if (backingWindowVisible) HyprlockPictures.tellScale(modelData.name, realScale)
        onBackingWindowVisibleChanged: if (backingWindowVisible) HyprlockPictures.tellScale(modelData.name, realScale)

        // Hide when fullscreen
        property list<HyprlandWorkspace> workspacesForMonitor: Hyprland.workspaces.values.filter(workspace => workspace.monitor && workspace.monitor.name == monitor?.name)
        property var activeWorkspaceWithFullscreen: workspacesForMonitor.filter(workspace => ((workspace.toplevels.values.filter(window => window.wayland?.fullscreen)[0] != undefined) && workspace.active))[0]
        visible: GlobalStates.screenLocked || HyprlockPictures.held || (!(activeWorkspaceWithFullscreen != undefined)) || !Config?.options.background.hideWhenFullscreen

        // Workspaces
        property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
        property list<var> relevantWindows: HyprlandData.windowList.filter(win => win.monitor == monitor?.id && win.workspace.id >= 0).sort((a, b) => a.workspace.id - b.workspace.id)
        property int lastWorkspaceId: relevantWindows[relevantWindows.length - 1]?.workspace.id || 10
        property int workspaceChunkSize: Config?.options.bar.workspaces.shown ?? 10
        property int totalWorkspaces: Math.ceil(lastWorkspaceId / workspaceChunkSize) * workspaceChunkSize
        // Wallpaper
        property bool wallpaperIsVideo: Config.options.background.wallpaperPath.endsWith(".mp4") || Config.options.background.wallpaperPath.endsWith(".webm") || Config.options.background.wallpaperPath.endsWith(".mkv") || Config.options.background.wallpaperPath.endsWith(".avi") || Config.options.background.wallpaperPath.endsWith(".mov")
        property string wallpaperPath: wallpaperIsVideo ? Config.options.background.thumbnailPath : Config.options.background.wallpaperPath
        property bool wallpaperSafetyTriggered: {
            const enabled = Config.options.workSafety.enable.wallpaper;
            const sensitiveWallpaper = (CF.StringUtils.stringListContainsSubstring(wallpaperPath.toLowerCase(), Config.options.workSafety.triggerCondition.fileKeywords));
            const sensitiveNetwork = (CF.StringUtils.stringListContainsSubstring(Network.networkName.toLowerCase(), Config.options.workSafety.triggerCondition.networkNameKeywords));
            return enabled && sensitiveWallpaper && sensitiveNetwork;
        }
        readonly property real parallaxRation: Config.options.background.parallax.workspaceZoom
        property real minSuitableScale: 1 // Some reasonable init, to be updated
        property real effectiveWallpaperScale: minSuitableScale * parallaxRation
        property bool sizeKnown: false
        property int wallpaperWidth: modelData.width // Some reasonable init value, to be updated
        property int wallpaperHeight: modelData.height // Some reasonable init value, to be updated
        // The zoom slider only stretches the picture, it is decoded in the new size after the slider stops
        property real decodedZoom: parallaxRation
        readonly property bool zooming: decodedZoom !== parallaxRation
        onParallaxRationChanged: zoomSettled.restart()
        Component.onCompleted: decodedZoom = parallaxRation // Not a binding from here on
        Timer {
            id: zoomSettled
            interval: 400
            onTriggered: {
                bgRoot.decodedZoom = bgRoot.parallaxRation;
                MenuBar.wallpaperZoom = bgRoot.parallaxRation;
            }
        }
        property real scaledWallpaperWidth: wallpaperWidth * effectiveWallpaperScale
        property real scaledWallpaperHeight: wallpaperHeight * effectiveWallpaperScale
        property real parallaxTotalPixelsX: Math.max(0, scaledWallpaperWidth - screen.width)
        property real parallaxTotalPixelsY: Math.max(0, scaledWallpaperHeight - screen.height)
        readonly property bool verticalParallax: Appearance.wallpaperMovesVertically(wallpaperWidth, wallpaperHeight)
        // Layer props
        screen: modelData
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: (GlobalStates.screenLocked && !scaleAnim.running) || lockEdited && DesktopEdit.raised ? WlrLayer.Overlay : WlrLayer.Bottom
        readonly property bool edited: DesktopEdit.active && DesktopEdit.screenName === modelData.name
        readonly property bool lockEdited: edited && DesktopEdit.board.readOnly // The widgets of the lock screen are edited here
        readonly property bool asLocked: GlobalStates.screenLocked || lockEdited // How it looks
        WlrLayershell.keyboardFocus: !edited || DesktopEdit.choosing ? WlrKeyboardFocus.None : DesktopEdit.grabbing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand // The dialog of files needs the keys
        WlrLayershell.namespace: "quickshell:background"
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: {
            if (!bgRoot.wallpaperSafetyTriggered || bgRoot.wallpaperIsVideo)
                return "transparent";
            return CF.ColorUtils.mix(Appearance.colors.colLayer0, Appearance.colors.colPrimary, 0.75);
        }
        Behavior on color { SFade {} }

        onWallpaperPathChanged: {
            bgRoot.updateZoomScale();
            // Clock position gets updated after zoom scale is updated
        }

        // Wallpaper zoom scale
        function updateZoomScale() {
            getWallpaperSizeProc.path = bgRoot.wallpaperPath;
            getWallpaperSizeProc.running = true;
        }
        Process {
            id: getWallpaperSizeProc
            property string path: bgRoot.wallpaperPath
            command: ["magick", "identify", "-format", "%w %h", path]
            stdout: StdioCollector {
                id: wallpaperSizeOutputCollector
                onStreamFinished: {
                    const output = wallpaperSizeOutputCollector.text;
                    const [width, height] = output.split(" ").map(Number);
                    const [screenWidth, screenHeight] = [bgRoot.screen.width, bgRoot.screen.height];
                    bgRoot.wallpaperWidth = width;
                    bgRoot.wallpaperHeight = height;
                    Qt.callLater(() => bgRoot.sizeKnown = true); // Decoding starts with the right size at once
                    if (width > 0 && height > 0) MenuBar.wallpaperSize = Qt.size(width, height);

                    // Perfect image; scale = 1
                    // Small picture; scale > 1; will zoom in the picture
                    // Big picture; scale < 1; will zoom out the picture
                    // Choose max number so every side will fit
                    bgRoot.minSuitableScale = Math.max(screenWidth / width, screenHeight / height);
                }
            }
        }

        Item {
            anchors.fill: parent

            Item { // What is behind the widgets of the lock screen, for their glass
                id: scene
                anchors.fill: parent

                // Wallpaper
                Item {
                    id: wallpaper
                    visible: opacity > 0 && !(lockLoader.item?.covers ?? false)
                    // A new wallpaper replaces the old one when it is ready, without a black screen in between
                    property bool hasPicture: false
                    opacity: (hasPicture && !bgRoot.wallpaperIsVideo) ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.duration(400); easing.type: Easing.OutCubic } }

                    // An Image keeps its pixels in RAM next to the copy on the GPU, 19 MB on a Full HD screen. So the picture is
                    // copied into a texture once and unloaded. A hidden window can lose its textures, so there it is loaded again
                    readonly property string file: bgRoot.wallpaperSafetyTriggered || !bgRoot.sizeKnown ? "" : bgRoot.wallpaperPath
                    readonly property size wanted: {
                        const scale = bgRoot.minSuitableScale * bgRoot.decodedZoom * bgRoot.devicePixelRatio;
                        return Qt.size(Math.round(bgRoot.wallpaperWidth * scale), Math.round(bgRoot.wallpaperHeight * scale));
                    }
                    // What is shown: the file itself or its copy in the size of the screen. A PNG is always unpacked whole, a big one
                    // took 75 MB more at each start. The copy is made by another process and serves from the next time on
                    property string picture: ""
                    property size pictureSize
                    function show(path: string): void {
                        pictureSize = wanted;
                        picture = path;
                    }
                    function tellMenuBar(): void { // It reads the file for its colors, and only after the picture here has left the RAM
                        MenuBar.pictureSize = picture === file ? Qt.size(bgRoot.wallpaperWidth, bgRoot.wallpaperHeight) : pictureSize;
                        MenuBar.picture = picture;
                    }
                    function choose(): void {
                        copyProc.running = false;
                        const small = bgRoot.wallpaperWidth * bgRoot.wallpaperHeight < wanted.width * wanted.height * 1.3;
                        if (file === "" || small || !(wanted.width > 0) || file.toLowerCase().endsWith(".svg")) return show(file);
                        copyProc.file = file;
                        copyProc.size = `${wanted.width}x${wanted.height}`;
                        copyProc.running = true;
                    }
                    onFileChanged: Qt.callLater(choose)
                    onWantedChanged: Qt.callLater(choose)
                    Process {
                        id: copyProc
                        property string file
                        property string size
                        // Prints the copy or an empty line, then makes the one that is missing. The name has the time of the file in it
                        command: ["bash", "-c", `
                            key=$(stat -Lc '%n %Y %s' -- "$1" | md5sum | cut -c1-20); out="$3/$key-$2.png"
                            if [ -s "$out" ]; then touch "$out"; echo "$out"; exit; fi
                            echo; mkdir -p "$3"; find "$3" -name '.*.png' -mmin +10 -delete
                            tmp=$(mktemp "$3/.XXXXXX.png") || exit
                            if nice magick '-[0]' -resize "$2!" -depth 8 -define png:compression-level=1 "png:$tmp" < "$1"; then mv -f "$tmp" "$out"; else rm -f "$tmp"; fi
                            ls -t "$3"/*.png | tail -n +7 | xargs -rd '\\n' rm -f`,
                            "wallpaper", file, size, CF.FileUtils.trimFileProtocol(`${Directories.cache}/media/wallpaper`)]
                        stdout: SplitParser {
                            onRead: line => wallpaper.show(line || copyProc.file)
                        }
                    }
                    FileView { // Only watches, it does not read
                        path: bgRoot.wallpaperPath
                        preload: false
                        printErrors: false
                        watchChanges: true
                        onFileChanged: changeSettled.restart()
                    }
                    Timer {
                        id: changeSettled // The file may still be being written
                        interval: 500
                        onTriggered: {
                            wallpaper.keptFile = ""; // Same name, another picture
                            bgRoot.updateZoomScale();
                            wallpaper.choose();
                        }
                    }
                    property string keptFile: ""
                    property size keptSize
                    Image {
                        id: decoded
                        anchors.fill: parent
                        readonly property bool kept: bgRoot.backingWindowVisible && wallpaper.keptFile === wallpaper.picture && wallpaper.keptSize === wallpaper.pictureSize
                        source: kept ? "" : wallpaper.picture
                        sourceSize: wallpaper.pictureSize
                        asynchronous: true
                        retainWhileLoading: true
                        cache: false
                        smooth: bgRoot.zooming
                        fillMode: Image.PreserveAspectCrop
                        onStatusChanged: {
                            if (status === Image.Ready) {
                                wallpaper.hasPicture = true;
                                if (bgRoot.backingWindowVisible) texture.scheduleUpdate();
                                else wallpaper.tellMenuBar();
                            } else if (status === Image.Error && wallpaper.picture !== wallpaper.file) { // The copy is damaged or gone
                                Quickshell.execDetached(["rm", "-f", wallpaper.picture]);
                                wallpaper.picture = wallpaper.file;
                            } else if (status === Image.Error || wallpaper.picture === "") {
                                wallpaper.hasPicture = false;
                            }
                        }
                    }
                    ShaderEffectSource {
                        id: texture
                        anchors.fill: parent
                        live: false
                        smooth: bgRoot.zooming
                        sourceItem: decoded
                        textureSize: wallpaper.pictureSize
                        onScheduledUpdateCompleted: {
                            if (decoded.status !== Image.Ready) return;
                            wallpaper.keptSize = wallpaper.pictureSize;
                            wallpaper.keptFile = wallpaper.picture;
                            Qt.callLater(wallpaper.tellMenuBar);
                        }
                    }
                    Connections {
                        target: bgRoot
                        function onBackingWindowVisibleChanged() {
                            if (!bgRoot.backingWindowVisible) wallpaper.keptFile = "";
                            else if (decoded.status === Image.Ready) texture.scheduleUpdate();
                        }
                    }

                    property int workspaceIndex: (bgRoot.monitor?.activeWorkspace?.id ?? 1) - 1
                    property real middleFraction: 0.5
                    property real fraction: {
                        // 0 - start of the picture
                        // 1 - end of the picture
                        if (bgRoot.totalWorkspaces <= 1) {
                            return middleFraction;
                        }
                        if (bgRoot.lockEdited) return 1; // There the workspace has the highest number, see Lock.qml
                        return Math.max(0, Math.min(1, workspaceIndex / (bgRoot.totalWorkspaces - 1)));
                    }

                    property real usedFractionX: {
                        let usedFraction = middleFraction;
                        if (Config.options.background.parallax.enableWorkspace && !bgRoot.verticalParallax) {
                            usedFraction = fraction;
                        }
                        if (Config.options.background.parallax.enableSidebar) {
                            let sidebarFraction = bgRoot.parallaxRation / bgRoot.workspaceChunkSize / 2;
                            usedFraction += (sidebarFraction * GlobalStates.sidebarRightOpen - sidebarFraction * GlobalStates.sidebarLeftOpen);
                        }
                        return Math.max(0, Math.min(1, usedFraction));
                    }
                    property real usedFractionY: {
                        let usedFraction = middleFraction;
                        if (Config.options.background.parallax.enableWorkspace && bgRoot.verticalParallax) {
                            usedFraction = fraction;
                        }
                        return Math.max(0, Math.min(1, usedFraction));
                    }

                    x: {
                        if (bgRoot.screen.width > width) {
                            // Center the picture
                            return (bgRoot.screen.width - width) / 2;
                        }
                        return - bgRoot.parallaxTotalPixelsX * usedFractionX;
                    }
                    y: {
                        if (bgRoot.screen.height > height) {
                            // Center the picture
                            return (bgRoot.screen.height - height) / 2;
                        }
                        return - bgRoot.parallaxTotalPixelsY * usedFractionY;
                    }

                    Behavior on x {
                        enabled: !bgRoot.zooming // Would leave a gap at the edge
                        NumberAnimation {
                            duration: Theme.duration(600)
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on y {
                        enabled: !bgRoot.zooming // Would leave a gap at the edge
                        NumberAnimation {
                            duration: Theme.duration(600)
                            easing.type: Easing.OutCubic
                        }
                    }
                    width: bgRoot.scaledWallpaperWidth
                    height: bgRoot.scaledWallpaperHeight
                }

                Loader {
                    id: lockLoader
                    anchors.fill: parent
                    active: bgRoot.asLocked || scaleAnim.running
                    property real progress: bgRoot.asLocked ? 1 : 0
                    Behavior on progress {
                        enabled: LockLook.blurred
                        NumberAnimation {
                            id: scaleAnim
                            duration: Theme.duration(400)
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
                        }
                    }
                    sourceComponent: LockBackdrop {
                        wallpaper: wallpaper
                        locked: bgRoot.asLocked
                        progress: lockLoader.progress
                    }
                }
            }

            WidgetCanvas {
                id: widgetCanvas
                width: parent.width
                height: parent.height
                readonly property real parallaxFactor: {
                    var f = Config.options.background.parallax.widgetsFactor;
                    return f / bgRoot.parallaxRation;
                }
                readonly property real baseWallpaperOffsetX: (bgRoot.screen.width - wallpaper.width) / 2
                readonly property real baseWallpaperOffsetY: (bgRoot.screen.height - wallpaper.height) / 2
                readonly property real wallpaperTotalOffsetX: wallpaper.x - baseWallpaperOffsetX
                readonly property real wallpaperTotalOffsetY: wallpaper.y - baseWallpaperOffsetY
                readonly property bool locked: bgRoot.asLocked
                x: wallpaperTotalOffsetX * parallaxFactor * !locked
                y: wallpaperTotalOffsetY * parallaxFactor * !locked

                transitions: Transition {
                    PropertyAnimation {
                        properties: "width,height"
                        duration: Theme.duration(400)
                        easing.type: Easing.OutCubic
                    }
                    AnchorAnimation {
                        duration: Theme.duration(400)
                        easing.type: Easing.OutCubic
                    }
                }

                WidgetLayer {
                    z: editing ? 1 : 0 // Or the clock would take the corner of a widget that lies over it
                    x: -widgetCanvas.x // Does not move with the wallpaper: it would go under the menu bar
                    y: -widgetCanvas.y
                    width: bgRoot.width
                    height: bgRoot.height
                    screen: bgRoot.modelData
                    // Without a picture here, as with a video, there is nothing to blur: the widgets are solid
                    backdrop: wallpaper.hasPicture && !bgRoot.wallpaperIsVideo ? wallpaper : null
                }

                FadeLoader {
                    id: clockLoader
                    shown: Config.options.lock.clock.look !== "none"
                    sourceComponent: ClockWidget {
                        locked: bgRoot.asLocked
                        screenWidth: bgRoot.screen.width
                        screenHeight: bgRoot.screen.height
                        scaledScreenWidth: bgRoot.screen.width
                        scaledScreenHeight: bgRoot.screen.height
                        wallpaperScale: 1
                        wallpaperSafetyTriggered: bgRoot.wallpaperSafetyTriggered
                    }
                    readonly property rect area: item ? Qt.rect(item.targetX, item.targetY, item.width, item.height) : Qt.rect(0, 0, 0, 0)
                }
                Timer { // By then the clock has found its place on the wallpaper
                    readonly property var old: Config.options.background.widgets
                    running: (old.weather.enable || old.clock.enable && !old.clock.showOnlyWhenLocked) && bgRoot.modelData === Quickshell.screens[0]
                    interval: 3000
                    onTriggered: {
                        if (!GlobalStates.screenLocked) DesktopWidgets.adoptOldClock(clockLoader.area);
                        DesktopWidgets.adoptOldWeather();
                    }
                }
            }

            Loader { // The same widgets for hyprlock, unseen
                active: HyprlockPictures.held && HyprlockPictures.zones !== null && lockBoard.filled
                sourceComponent: HyprlockBoard { screen: bgRoot.modelData }
            }
            Loader { // The bar with the password, only to look at
                anchors.fill: parent
                active: bgRoot.lockEdited
                sourceComponent: LockSurface {
                    enabled: false
                    preview: true
                    context: LockContext {}
                }
            }
            Loader { // The widgets of the lock screen, while there is something to see
                id: lockBoard
                anchors.fill: parent
                readonly property bool filled: Object.keys(LockWidgets.known).length > 0 // Always read: the settings call its ipc, so it has to be there
                // The gallery takes its place once, above the bar: that one has to be known by then
                readonly property bool wanted: bgRoot.lockEdited ? LockWidgets.zones[bgRoot.modelData.name]?.bar !== undefined : GlobalStates.screenLocked && filled
                active: false
                onWantedChanged: update()
                Component.onCompleted: update()
                function update(): void {
                    if (!wanted) return gone.start();
                    gone.stop();
                    active = true;
                }
                Timer { id: gone; interval: 500; onTriggered: lockBoard.active = false } // The editor leaves by itself
                sourceComponent: WidgetLayer {
                    id: lockLayer
                    board: LockWidgets
                    screen: bgRoot.modelData
                    backdrop: LockLook.kind !== "wallpaper" || wallpaper.hasPicture && !bgRoot.wallpaperIsVideo ? scene : null
                    readonly property LockClockZone clockZone: LockClockZone { screenName: bgRoot.modelData.name; clock: clockLoader.item as ClockWidget }
                }
            }
        }
    }
}
