pragma ComponentBehavior: Bound
import qs.services
import qs.kit
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.quickLook
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../../../../common/functions/desktopGrid.js" as Grid

/**
 * A picture, or one of a folder that changes with the hour. SAsyncImage of the kit decodes a picture in its full size: 24 megapixels
 * are 96 MB. This one is decoded in the size of the widget.
 */
WidgetContent {
    id: root
    readonly property string path: {
        const text = (options.path ?? "").trim();
        if (text.startsWith("file://")) try { return decodeURIComponent(text.slice(7)); } catch (e) { return text.slice(7); }
        return text.replace(/^~(?=\/|$)/, Quickshell.env("HOME"));
    }
    // Hours since 1970 in local time, so that a day ends at midnight. The clock of the shell ticks anyway, there is no timer here
    readonly property int hour: Math.floor((DateTime.clock.date.getTime() / 60000 - DateTime.clock.date.getTimezoneOffset()) / 60)
    readonly property int turn: Math.floor(hour / (options.every || 1)) // Counted from the time: after a start it is the same picture

    property var files: null // [{ path, changed }], null: not looked yet
    property bool isFolder: false
    readonly property int at: files?.length ? turn % files.length : 0
    readonly property var file: files?.[at] ?? null
    readonly property string name: FileUtils.trimFileExt(FileUtils.fileNameForPath(file?.path ?? ""))

    function look(): void {
        finder.running = false;
        if (path.startsWith("/")) finder.running = true;
        else files = [];
    }
    onPathChanged: { files = null; Qt.callLater(look); }
    onTurnChanged: if (isFolder) look() // There may be new ones
    Component.onCompleted: look()
    Process {
        id: finder
        command: ["find", "-L", root.path, "-maxdepth", "1", "(", "-type", "f", "-o", "-type", "d", ")", "-printf", "%d\t%y\t%T@\t%p\n"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = text.split("\n").map(line => line.match(/^(\d)\t(.)\t([^\t]*)\t(.*)$/)).filter(line => line);
                root.isFolder = found.some(line => line[1] === "0" && line[2] === "d");
                const files = found.filter(line => line[2] === "f" && (!root.isFolder || /\/[^.\/][^\/]*\.(jpe?g|png|webp|avif|gif|svg|tiff?)$/i.test(line[4])));
                root.files = files.map(line => ({ path: line[4], changed: line[3] })).sort((a, b) => a.path < b.path ? -1 : a.path > b.path ? 1 : 0);
            }
        }
    }
    FileView { // Only tells that the picture is changed, gone or back. It does not read it
        path: root.file?.path ?? (root.path.startsWith("/") ? root.path : "")
        preload: false
        printErrors: false
        watchChanges: true
        onFileChanged: root.look()
    }

    readonly property bool captioned: options.caption && file !== null
    readonly property real pictureEnd: captioned && !edgeToEdge ? caption.height + Math.round(6 * Theme.textScale) : 0 // Room below it. Over a photo without margins the caption lies on it

    readonly property color captionInk: edgeToEdge ? "#ffffff" : Theme.label

    summary: file ? name : notice.title
    picture: notice.visible ? null : cut
    clickable: file !== null
    onClicked: QuickLook.open(file.path, notice.visible ? null : QuickLook.placeOf(cut, 0, 0, cut.radius)) // The window of the wallpaper covers the screen
    edgeToEdge: options.fit !== "fit"

    WidgetNotice {
        id: notice
        visible: root.files !== null && root.file === null || photo.status === Image.Error
        widget: root
        icon: root.path === "" ? "add_photo_alternate" : root.file || root.isFolder ? "broken_image" : "hide_image"
        title: root.path === "" ? Translation.tr("No photo chosen") : root.file ? Translation.tr("Couldn't load the image") : root.isFolder ? Translation.tr("No pictures here") : Translation.tr("File not found")
        note: root.path === "" ? "" : FileUtils.fileNameForPath(root.file?.path ?? root.path.replace(/\/+$/, ""))
    }
    Item {
        id: frame
        x: root.edgeToEdge ? -root.margin : 0
        y: x
        width: parent.width - x * 2
        height: parent.height - y * 2 - root.pictureEnd
        visible: !notice.visible
        ClippingRectangle {
            id: cut
            anchors.centerIn: parent
            readonly property bool fitted: !root.edgeToEdge && photo.paintedWidth > 0
            width: fitted ? Math.min(parent.width, photo.paintedWidth) : parent.width
            height: fitted ? Math.min(parent.height, photo.paintedHeight) : parent.height
            radius: root.edgeToEdge ? root.outerRadius : Math.max(Theme.radius.small, Theme.concentric(root.outerRadius, root.margin)) // With large text the margin is as wide as the radius
            color: "transparent"
            StyledImage {
                id: photo
                anchors.centerIn: parent
                width: frame.width
                height: frame.height
                source: root.file ? `file://${root.file.path.split("/").map(encodeURIComponent).join("/")}#${root.file.changed}` : "" // With the time a changed file is read again
                fillMode: root.edgeToEdge ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                autoTransform: true // Photos of a phone lie on their side
                cache: false
                sourceSize: { // Of the size it settles in: while the widget is stretched its own changes with every frame
                    const dpr = (QsWindow.window as QsWindow)?.devicePixelRatio ?? 1, steps = Grid.SIZES[root.size], step = Math.round(Grid.STEP * Theme.textScale);
                    const rest = Math.round(Grid.GAP * Theme.textScale) + (root.edgeToEdge ? 0 : root.margin * 2);
                    return Qt.size(Math.ceil((steps.columns * step - rest) * dpr), Math.ceil((steps.rows * step - rest - root.pictureEnd) * dpr));
                }
            }
            Rectangle { // White text needs 0.54 of black over a white photo. All of the text lies on the even part
                id: scrim
                visible: root.edgeToEdge && caption.visible
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: root.margin + caption.height + fade
                readonly property real fade: Math.round(28 * Theme.textScale)
                readonly property color shade: Qt.alpha("#000000", Theme.increaseContrast ? 0.8 : 0.6)
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.alpha(scrim.shade, 0) }
                    GradientStop { position: scrim.fade / scrim.height; color: scrim.shade }
                }
            }
        }
    }
    Column {
        id: caption
        visible: root.captioned && !notice.visible
        anchors.bottom: parent.bottom
        width: parent.width
        Item {
            width: parent.width
            height: title.height
            SText { id: title; width: parent.width - (number.visible ? number.width + 8 : 0); text: root.name; elide: Text.ElideMiddle; emphasized: root.size === "large"; color: root.captionInk }
            SText {
                id: number
                visible: root.size !== "small" && root.isFolder
                anchors { right: parent.right; baseline: title.baseline }
                text: Translation.tr("%1 of %2").arg(root.at + 1).arg(root.files?.length ?? 0)
                font.pixelSize: root.smallText
                color: root.captionInk
            }
        }
        SText {
            visible: root.size === "large"
            width: parent.width
            text: FileUtils.fileNameForPath(FileUtils.parentDirectory(root.file?.path ?? ""))
            font.pixelSize: root.smallText
            elide: Text.ElideMiddle
            color: root.captionInk
        }
    }
}
