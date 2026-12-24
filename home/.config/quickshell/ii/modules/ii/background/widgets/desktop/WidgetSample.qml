pragma ComponentBehavior: Bound
import qs.services
import qs.kit
import qs.modules.common
import QtQuick

/** A live widget that is not on the desktop yet, in its real size: for the gallery and under the pointer. */
Item {
    id: root
    required property WidgetBoard board
    required property var screen
    required property string type
    required property string size
    property var options: null // Those that differ from the usual ones
    property Item backdrop: null
    property WallpaperBlur blur: null
    property bool floats: false // Under the pointer, as it will be on the desktop
    readonly property var entry: ({ type, options })
    readonly property var look: root.board.lookOf(entry)
    readonly property real radius: Theme.radius.sheet
    readonly property real margin: Math.round(16 * Theme.textScale)
    readonly property var content: loader.item // A WidgetContent. By that name the type can be another one: this file is loaded by its path
    readonly property rect box: root.board.boxOf(screen, extent, { column: 0, row: 0 })
    readonly property var extent: root.board.extentFor(type, size, options)
    width: box.width
    height: box.height

    WidgetBackground {
        id: ground
        anchors.fill: parent
        shown: !(root.content?.bare ?? false)
        backdrop: root.backdrop
        blur: root.blur
        look: root.look
        edge: root.floats
        radius: root.radius
        shadow: root.floats
    }
    SFieldRedacted {
        id: inside
        anchors { fill: parent; margins: root.margin }
        isRedacted: root.content?.loading ?? false
        shimmer: false
        enabled: false
        readonly property bool isPicture: true // The tile around it is what one presses
        Loader {
            id: loader
            width: root.width - root.margin * 2
            height: root.height - root.margin * 2
            readonly property string file: WidgetKinds.sourceOf(root.type)
            function load(): void {
                if (file !== "") setSource(file, { size: root.board.nameOf(root.extent), sample: !root.floats, readOnly: root.board.readOnly, options: root.board.valuesOf(root.entry), outerRadius: root.radius, margin: root.margin });
            }
            Component.onCompleted: load()
            onLoaded: {
                item.size = Qt.binding(() => root.board.nameOf(root.extent));
                item.backdrop = Qt.binding(() => root.content?.bare ? null : root.look.style !== "none" ? ground : root.floats ? root.backdrop : null);
                item.plated = Qt.binding(() => root.look.style !== "none");
            }
        }
    }
    WidgetReadable { // Without a background the usual ink is right on the panel of the gallery
        anchors.fill: parent
        content: inside
        widget: root.content
        look: root.look
        backdrop: root.backdrop
        wanted: root.floats || !plain
    }
}
