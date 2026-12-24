import QtQuick
import Quickshell.Io
import qs.modules.common
import qs.modules.common.functions

/**
 * The current wallpaper or another `picture`, small. Decoding the original here would take tens of megabytes that the process does not give back,
 * so another process makes a small copy. The time is compared too: a random wallpaper always has the same file name.
 */
Image {
    id: root
    property string picture: ""
    readonly property var background: Config.options.background
    readonly property bool video: /\.(mp4|webm|mkv|avi|mov)$/i.test(background.wallpaperPath)
    readonly property string original: FileUtils.trimFileProtocol(picture || (video ? background.thumbnailPath : background.wallpaperPath))
    readonly property string copy: `${FileUtils.trimFileProtocol(Directories.genericCache)}/quickshell/settings/${Qt.md5(original)}.jpg`
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    cache: false
    onOriginalChanged: {
        source = "";
        shrink.running = false;
        shrink.running = original !== "";
    }
    Component.onCompleted: shrink.running = original !== ""
    Process {
        id: shrink
        command: ["bash", "-c", '[[ $2 -nt $1 ]] || { mkdir -p "${2%/*}" && magick "$1[0]" -resize 1100x -quality 88 "$2"; }', "bash", root.original, root.copy]
        onExited: code => root.source = Qt.resolvedUrl("file://" + (code === 0 ? root.copy : root.original))
    }
}
