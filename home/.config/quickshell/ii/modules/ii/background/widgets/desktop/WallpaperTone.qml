import qs.services
import qs.modules.common
import QtQuick

/** How bright the wallpaper is under this item, 0…1, or -1 while it is not known. For ink that lies right on it. */
Item {
    id: root
    property bool wanted: true
    property real wallpaper: -1
    property bool ofLock: false // On the board of the lock screen: something else is behind it, see LockLook
    readonly property real luminance: ofLock ? LockLook.lightOver(wallpaper) : wallpaper
    // The place is the middle position of the parallax, a bit aside does not matter for a mean
    function locate(): void {
        let item = root.parent;
        while (item && !item.board) item = item.parent;
        ofLock = item?.board.readOnly ?? false;
        const w = MenuBar.pictureSize.width, h = MenuBar.pictureSize.height, window = root.Window.window;
        if (!wanted || !window || !(w > 0) || !(h > 0)) return;
        const scale = Math.max(window.width / w, window.height / h) * MenuBar.wallpaperZoom, at = mapToItem(null, 0, 0);
        const x = (w - window.width / scale) / 2 + at.x / scale, y = (h - window.height / scale) / 2 + at.y / scale;
        wallpaper = WallpaperLight.under(x / w, y / h, width / scale / w, height / scale / h);
    }
    property point last
    Connections { // Only when the window draws a frame anyway
        target: root.wanted ? root.Window.window : null
        function onAfterAnimating(): void {
            const at = root.mapToItem(null, 0, 0);
            if (Math.abs(at.x - root.last.x) + Math.abs(at.y - root.last.y) < 8) return;
            root.last = at;
            root.locate();
        }
    }
    Connections { target: WallpaperLight; function onCellsChanged(): void { root.locate(); } }
    Connections { target: MenuBar; function onPictureSizeChanged(): void { root.locate(); } function onWallpaperZoomChanged(): void { root.locate(); } }
    onWidthChanged: Qt.callLater(locate)
    onHeightChanged: Qt.callLater(locate)
    // Counted, so that the picture is read only for those that need it
    property bool counted: false
    function count(needed: bool): void {
        if (needed === counted) return;
        counted = needed;
        WallpaperLight.users += needed ? 1 : -1;
        if (needed) Qt.callLater(locate);
    }
    onWantedChanged: count(wanted)
    Component.onCompleted: count(wanted)
    Component.onDestruction: count(false)
}
