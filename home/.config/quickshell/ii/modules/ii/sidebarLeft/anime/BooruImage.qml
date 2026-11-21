pragma ComponentBehavior: Bound
import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.utils
import qs.modules.ii.wallpaperSelector
import QtQuick
import Quickshell
import Quickshell.Hyprland

/** A picture of a board with its menu: the button in the corner, or the right click. */
SControl {
    id: root
    property var imageData
    property var rowHeight
    property bool manualDownload: false
    property string previewDownloadPath
    property string downloadPath
    property string nsfwPath
    property string fileName: decodeURIComponent((imageData.file_url).substring((imageData.file_url).lastIndexOf('/') + 1))
    property string filePath: `${root.previewDownloadPath}/${root.fileName}`
    property real imageRadius: Theme.radius.control
    property bool showActions: false
    property Item bounds: null // The panel takes clicks only over itself, a menu must not hang out of it
    property real shownRatio: imageData.aspect_ratio

    implicitWidth: rowHeight * shownRatio
    implicitHeight: rowHeight
    label: imageData.tags || fileName
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: openMenu()
    onRightClicked: openMenu()

    function openMenu(): void {
        menu.active = true;
        if (!bounds) { menu.item.open(button); return; }
        const corner = button.mapToItem(bounds, 0, button.height + 4);
        menu.item.openAt(bounds, Math.max(0, Math.min(corner.x, bounds.width - menu.item.roomNeeded)), corner.y);
    }
    function visit(address: string): void {
        Hyprland.dispatch("hl.config({cursor = {no_warps = true}})");
        Qt.openUrlExternally(address);
        Hyprland.dispatch("hl.config({cursor = {no_warps = false}})");
    }
    function download(): void {
        const quote = StringUtils.shellSingleQuoteEscape;
        const folder = imageData.is_nsfw ? nsfwPath : downloadPath;
        const agent = Config.options?.networking?.userAgent ?? "";
        const header = agent ? ` -H 'User-Agent: ${quote(agent)}'` : "";
        Quickshell.execDetached(["bash", "-c",
            `mkdir -p '${folder}' && curl '${quote(imageData.file_url)}'${header} -o '${folder}/${quote(fileName)}' && notify-send '${quote(Translation.tr("Download complete"))}' '${folder}/${quote(fileName)}' -a '${quote(Translation.tr("Shell"))}'`
        ]);
    }

    ImageDownloaderProcess {
        running: root.manualDownload
        filePath: root.filePath
        sourceUrl: root.imageData.preview_url ?? root.imageData.sample_url
        onDone: (path, width, height) => {
            picture.source = "";
            picture.source = path;
            if (root.imageData.width && root.imageData.height) return;
            root.imageData.width = width;
            root.imageData.height = height;
            root.imageData.aspect_ratio = root.shownRatio = width / height;
        }
    }
    Image {
        id: picture
        visible: false
        asynchronous: true
        source: root.imageData.preview_url ?? ""
        sourceSize.height: Math.ceil(root.rowHeight * 1.5)
    }
    Rectangle {
        anchors.fill: parent
        radius: root.imageRadius
        color: Theme.fill2
        visible: picture.status !== Image.Ready
        SSpinner { anchors.centerIn: parent; visible: picture.status === Image.Loading || root.manualDownload && picture.status === Image.Null; running: visible }
        SIcon { anchors.centerIn: parent; visible: picture.status === Image.Error && !root.manualDownload; name: "broken_image"; size: 26; color: Theme.label3 }
    }
    RoundedImage {
        anchors.fill: parent
        source: picture
        radius: root.imageRadius
        opacity: root.down ? 0.8 : 1
    }
    SFocusRing { shown: root.focusVisible; targetRadius: root.imageRadius }
    SHelpTag { text: root.imageData.tags ?? "" }
    Rectangle { // The picture under it may be of any color
        x: parent.width - width - 8
        y: 8
        width: 28
        height: 28
        radius: height / 2
        color: Qt.alpha(Theme.raisedBg, 0.8)
        SButton {
            id: button
            anchors.fill: parent
            borderShape: "circle"
            icon: "more_vert"
            focusable: false // The picture opens the same menu
            label: Translation.tr("Actions")
            onTriggered: root.openMenu()
        }
    }
    Loader { // Most pictures never open theirs
        id: menu
        active: false
        sourceComponent: SMenu {
            opaque: true // It lies over the pictures
            label: root.fileName
            readonly property real roomNeeded: widest.width + 72 // The width of an open menu is not public
            readonly property TextMetrics widest: TextMetrics { font.family: Theme.fontFamily; font.pixelSize: Theme.textSize("body"); text: root.imageData.source ? Translation.tr("Open the source page (%1)").arg(StringUtils.getDomain(root.imageData.source)) : Translation.tr("Open the file link") }
            onOpened: root.showActions = true
            onClosed: root.showActions = false
            items: [
                { text: Translation.tr("Open the file link"), icon: "open_in_new", action: () => root.visit(root.imageData.file_url) },
                { text: Translation.tr("Open the source page (%1)").arg(StringUtils.getDomain(root.imageData.source ?? "")), icon: "link", hidden: !root.imageData.source, action: () => root.visit(root.imageData.source) },
                { text: Translation.tr("Download"), icon: "download", action: () => root.download() },
            ]
        }
    }
}
