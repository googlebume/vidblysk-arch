import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.kit
import qs.modules.common.functions
import qs.modules.common.widgets.widgetCanvas

AbstractWidget {
    id: root

    required property int screenWidth
    required property int screenHeight
    required property int scaledScreenWidth
    required property int scaledScreenHeight
    required property real wallpaperScale
    property bool visibleWhenLocked: false
    property bool locked: GlobalStates.screenLocked // Or how it looks then, for a preview
    required property var configEntry // Has x and y
    required property string placementStrategy // free, leastBusy, mostBusy
    property var foundPlace: null // Of leastBusyRegionProc: where its middle is
    property size usualSize: Qt.size(0, 0) // While it is empty
    readonly property bool placed: placementStrategy !== "free" && foundPlace !== null
    readonly property real targetX: placed ? foundPlace.x - (width > 1 ? width : usualSize.width) / 2 : Math.max(0, Math.min(configEntry.x, scaledScreenWidth - width))
    readonly property real targetY: placed ? foundPlace.y - (height > 1 ? height : usualSize.height) / 2 : Math.max(0, Math.min(configEntry.y, scaledScreenHeight - height))
    x: targetX
    y: targetY
    visible: opacity > 0
    opacity: (locked && !visibleWhenLocked) ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: Theme.duration(200); easing.type: Easing.OutCubic } }
    scale: (draggable && containsPress) ? 1.05 : 1
    Behavior on scale { SSpring { dampingFraction: 0.7; epsilon: 0.001 } }

    draggable: placementStrategy === "free"
    onReleased: {
        if (!draggable) return; // It stands where its look puts it, the saved place waits
        configEntry.x = root.x;
        configEntry.y = root.y;
    }

    property bool needsColText: false
    property color dominantColor: Appearance.colors.colPrimary
    property bool dominantColorIsDark: dominantColor.hslLightness < 0.5
    property color colText: {
        const onNormalBackground = locked && LockLook.veiled
        const adaptiveColor = ColorUtils.colorWithLightness(Appearance.colors.colPrimary, (dominantColorIsDark ? 0.8 : 0.12))
        return onNormalBackground ? Appearance.colors.colOnLayer0 : adaptiveColor;
    }

    readonly property string wallpaperPath: LockLook.path

    Connections {
        target: LockLook
        function onColorChanged() { root.refreshPlacementIfNeeded() }
    }
    onWallpaperPathChanged: refreshPlacementIfNeeded()
    onPlacementStrategyChanged: refreshPlacementIfNeeded()
    Connections {
        target: Config
        function onReadyChanged() { root.refreshPlacementIfNeeded() }
    }
    function refreshPlacementIfNeeded() {
        if (!Config.ready) return;
        if (root.placementStrategy === "free" && !root.needsColText) return;
        if (root.wallpaperPath === "") { // A color has no calm places
            leastBusyRegionProc.running = false;
            root.foundPlace = null;
            root.dominantColor = LockLook.color;
            return;
        }
        leastBusyRegionProc.wallpaperPath = root.wallpaperPath;
        leastBusyRegionProc.running = false;
        leastBusyRegionProc.running = true;
    }
    Process {
        id: leastBusyRegionProc
        property string wallpaperPath: root.wallpaperPath
        // TODO: make these less arbitrary
        property int contentWidth: 300
        property int contentHeight: 300
        property int horizontalPadding: 200
        property int verticalPadding: 200
        command: [Quickshell.shellPath("scripts/images/least-busy-region-venv.sh") // Comments to force the formatter to break lines
            , "--screen-width", Math.round(root.scaledScreenWidth) //
            , "--screen-height", Math.round(root.scaledScreenHeight) //
            , "--width", contentWidth //
            , "--height", contentHeight //
            , "--horizontal-padding", horizontalPadding //
            , "--vertical-padding", verticalPadding //
            , wallpaperPath //
            , ...(root.placementStrategy === "mostBusy" ? ["--busiest"] : [])
            // "--visual-output",
        ]
        stdout: StdioCollector {
            id: leastBusyRegionOutputCollector
            onStreamFinished: {
                const output = leastBusyRegionOutputCollector.text;
                // console.log("[Background] Least busy region output:", output)
                if (output.length === 0) return;
                const parsedContent = JSON.parse(output);
                root.dominantColor = parsedContent.dominant_color || Appearance.colors.colPrimary;
                if (root.placementStrategy === "free") return;
                root.foundPlace = Qt.point(parsedContent.center_x * root.wallpaperScale, parsedContent.center_y * root.wallpaperScale);
            }
        }
    }
}

