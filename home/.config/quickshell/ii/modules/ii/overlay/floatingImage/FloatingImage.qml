pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.utils
import qs.modules.ii.overlay
import qs.kit

StyledOverlayWidget {
    id: root
    showClickabilityButton: false
    resizable: false
    clickthrough: true

    property string imageSource: Config.options.overlay.floatingImage.imageSource
    property real scaleFactor: Config.options.overlay.floatingImage.scale
    property int imageWidth: 0
    property int imageHeight: 0
    property bool failed: false
    readonly property bool hasImage: imageWidth > 0 && imageHeight > 0 && !failed

    // Override to always save 0 size
    function savePosition(xPos = root.x, yPos = root.y, width = 0, height = 0) {
        root.persistentStateEntry.x = Math.round(xPos);
        root.persistentStateEntry.y = Math.round(yPos);
        root.persistentStateEntry.width = 0
        root.persistentStateEntry.height = 0
    }

    onImageSourceChanged: {
        root.failed = false;
        root.imageWidth = root.imageHeight = 0;
        animatedImage.source = "";
        imageDownloader.running = false;
        imageDownloader.running = root.imageSource !== "";
    }

    contentItem: ClippingRectangle {
        anchors.fill: parent
        implicitWidth: root.hasImage ? root.imageWidth * root.scaleFactor : 260
        implicitHeight: root.hasImage ? root.imageHeight * root.scaleFactor : 160
        color: root.hasImage && root.actuallyPinned ? "transparent" : Appearance.colors.colLayer1
        radius: root.contentRadius

        WheelHandler {
            onWheel: event => {
                const step = event.angleDelta.y > 0 ? 0.1 : event.angleDelta.y < 0 ? -0.1 : 0;
                Config.options.overlay.floatingImage.scale = Math.max(0.1, Math.min(5, Config.options.overlay.floatingImage.scale + step));
            }
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        }

        SProgressView {
            anchors.centerIn: parent
            visible: !root.hasImage && imageDownloader.running
            progressViewStyle: "circular"
            label: Translation.tr("Loading…")
        }
        SContentUnavailable {
            anchors.fill: parent
            visible: !root.hasImage && !imageDownloader.running
            icon: root.failed ? "broken_image" : "imagesmode"
            title: root.failed ? Translation.tr("Cannot load the image") : Translation.tr("No image")
        }

        AnimatedImage {
            id: animatedImage
            anchors.centerIn: parent
            width: root.imageWidth * root.scaleFactor
            height: root.imageHeight * root.scaleFactor
            sourceSize: {
                const dpr = (QsWindow.window as QsWindow)?.devicePixelRatio ?? 1;
                return Qt.size(width * dpr, height * dpr);
            }
            playing: visible && root.hasImage
            asynchronous: true
            cache: false // It would keep every frame decoded
            source: ""
            onStatusChanged: if (status === AnimatedImage.Error) root.failed = true

            ImageDownloaderProcess {
                id: imageDownloader
                running: root.imageSource !== ""
                filePath: Qt.resolvedUrl(Directories.tempImages + "/" + Qt.md5(root.imageSource))
                sourceUrl: root.imageSource
                onExited: exitCode => { if (exitCode !== 0) root.failed = true; }
                onDone: (path, width, height) => {
                    root.imageWidth = width;
                    root.imageHeight = height;
                    animatedImage.source = path;
                }
            }
        }
    }
}
