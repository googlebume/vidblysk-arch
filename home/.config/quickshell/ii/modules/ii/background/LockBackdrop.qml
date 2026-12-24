import qs.services
import qs.modules.common
import QtQuick
import QtQuick.Effects

/** What the lock screen puts over the wallpaper: its own picture or color, the blur and the dimming. See LockLook.qml */
Item {
    id: root
    required property Item wallpaper // In place, may be larger than the screen
    property bool locked: true // Not any more: it goes away
    property real progress: 1 // Of the magnification
    property bool small: false // For a preview: `wallpaper` is a small copy of whatever picture is chosen
    readonly property bool loads: LockLook.kind === "picture" && !small
    readonly property bool own: LockLook.kind === "color" || loads
    readonly property bool covers: own ? LockLook.kind === "color" || picture.status === Image.Ready : LockLook.blurred // The wallpaper itself is not seen

    Item {
        id: zoomed
        x: root.own ? 0 : root.wallpaper.x
        y: root.own ? 0 : root.wallpaper.y
        width: root.own ? root.width : root.wallpaper.width
        height: root.own ? root.height : root.wallpaper.height
        scale: LockLook.blurred ? 1 + (Config.options.lock.blur.extraZoom - 1) * root.progress : 1

        Image {
            id: picture
            anchors.fill: parent
            visible: root.loads && !LockLook.blurred && root.locked
            source: root.loads ? Qt.resolvedUrl("file://" + encodeURI(LockLook.path).replace(/[?#]/g, encodeURIComponent)) : ""
            sourceSize: { // Only as many pixels as are seen
                if (!root.loads) return undefined;
                const image = LockLook.pictureSize, scale = Math.min(1, Math.max(root.width / image.width, root.height / image.height) * Screen.devicePixelRatio);
                return Qt.size(Math.round(image.width * scale), Math.round(image.height * scale));
            }
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
        }
        Loader {
            anchors.fill: parent
            active: LockLook.blurred
            sourceComponent: MultiEffect { // Not GaussianBlur of Qt5Compat: it compiles its shader while the shell runs, and the compiler stays in memory
                source: root.loads && picture.status === Image.Ready && root.locked ? picture : root.wallpaper
                autoPaddingEnabled: false
                blurEnabled: true
                readonly property real reach: Config.options.lock.blur.radius * 1.28 / blurMax // As wide as a gaussian blur of this radius
                blurMax: 64
                blur: root.locked ? Math.min(1, reach) : 0
                blurMultiplier: Math.max(0, reach - 1)
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        visible: LockLook.kind === "color" && root.locked
        color: LockLook.color
    }
    Rectangle {
        anchors.fill: parent
        visible: root.locked
        color: Qt.alpha(Appearance.colors.colLayer0Base, LockLook.dim)
    }
}
