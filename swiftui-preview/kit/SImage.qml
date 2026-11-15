import QtQuick

/**
 * Image("name").resizable().scaledToFit(). contentMode: none (own size, in the middle), fit, fill, stretch.
 * resizingMode: "tile" repeats, capInsets keeps the corners. renderingMode: "template" paints the shape in `tint`.
 */
Item {
    id: root
    property url source
    property string contentMode: "fit"
    property string resizingMode: "stretch" // stretch, tile
    property var capInsets: null // [top, leading, bottom, trailing]
    property string interpolation: "medium" // none, low, medium, high
    property string renderingMode: "original" // original, template
    property color tint: Theme.accent
    property string orientation: "up" // up, down, left, right, upMirrored, downMirrored, leftMirrored, rightMirrored
    property real aspectRatio: 0 // .aspectRatio(16/9, …), 0: of the picture
    property string label // Empty: decorative, screen readers skip it
    property bool asynchronous: false
    readonly property int status: picture.status
    readonly property size natural: turned ? Qt.size(picture.implicitHeight, picture.implicitWidth) : Qt.size(picture.implicitWidth, picture.implicitHeight)
    readonly property bool turned: orientation.startsWith("left") || orientation.startsWith("right")
    readonly property real ratio: aspectRatio > 0 ? aspectRatio : natural.height > 0 ? natural.width / natural.height : 1
    readonly property size box: { // Size of the picture before the turn
        if (contentMode === "none") return Qt.size(picture.implicitWidth, picture.implicitHeight);
        let w = width, h = height;
        if (contentMode !== "stretch" && resizingMode !== "tile" && !capInsets) { const wide = width / Math.max(1, height) > ratio; if (wide === (contentMode === "fit")) w = height * ratio; else h = width / ratio; }
        return turned ? Qt.size(h, w) : Qt.size(w, h);
    }
    implicitWidth: natural.width; implicitHeight: natural.height
    clip: contentMode === "fill" || contentMode === "none"
    Accessible.role: Accessible.Graphic
    Accessible.name: label
    Accessible.ignored: label === ""
    SVisualEffect {
        anchors.centerIn: parent
        width: root.box.width; height: root.box.height
        rotation: ({ down: 180, downMirrored: 180, right: 90, rightMirrored: 90, left: -90, leftMirrored: -90 })[root.orientation] ?? 0
        colorMatrix: root.renderingMode === "template" ? [0, 0, 0, 0, root.tint.r, 0, 0, 0, 0, root.tint.g, 0, 0, 0, 0, root.tint.b, 0, 0, 0, root.tint.a, 0] : null
        Image {
            id: picture
            visible: root.capInsets === null
            anchors.fill: parent
            source: root.source
            asynchronous: root.asynchronous
            mirror: root.orientation.endsWith("Mirrored")
            smooth: root.interpolation !== "none"
            mipmap: root.interpolation === "high" || root.interpolation === "medium"
            cache: mipmap // The cached texture cannot be with mipmaps and without
            fillMode: root.resizingMode === "tile" && root.contentMode !== "none" ? Image.Tile : Image.Stretch
            horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop
        }
        BorderImage {
            visible: root.capInsets !== null
            anchors.fill: parent
            source: root.capInsets ? root.source : ""
            smooth: root.interpolation !== "none"
            border { top: root.capInsets?.[0] ?? 0; left: root.capInsets?.[1] ?? 0; bottom: root.capInsets?.[2] ?? 0; right: root.capInsets?.[3] ?? 0 }
            horizontalTileMode: root.resizingMode === "tile" ? BorderImage.Repeat : BorderImage.Stretch
            verticalTileMode: horizontalTileMode
        }
    }
}
