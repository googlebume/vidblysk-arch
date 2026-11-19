pragma ComponentBehavior: Bound
import qs.services
import qs.kit
import qs.modules.common
import QtQuick

/** A live widget that is not on the desktop yet, in its real size: for the gallery and under the pointer. */
Item {
    id: root
    required property var screen
    required property string type
    required property string size
    property var options: null // Those that differ from the usual ones
    property Item backdrop: null
    property WallpaperBlur blur: null
    property bool floats: false // Under the pointer, as it will be on the desktop
    readonly property var entry: ({ type, options })
    readonly property var look: DesktopWidgets.lookOf(entry)
    readonly property real radius: Theme.radius.sheet
    readonly property real margin: Math.round(16 * Theme.textScale)
    readonly property var content: loader.item // A WidgetContent. By that name the type can be another one: this file is loaded by its path
    readonly property rect box: DesktopWidgets.boxOf(screen, extent, { column: 0, row: 0 })
    readonly property var extent: DesktopWidgets.extentFor(type, size, options)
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
            readonly property string file: DesktopWidgets.sourceOf(root.type)
            function load(): void {
                if (file !== "") setSource(file, { size: DesktopWidgets.nameOf(root.extent), sample: !root.floats, options: DesktopWidgets.valuesOf(root.entry), outerRadius: root.radius, margin: root.margin });
            }
            Component.onCompleted: load()
            onLoaded: {
                item.size = Qt.binding(() => DesktopWidgets.nameOf(root.extent));
                item.backdrop = Qt.binding(() => root.content?.bare ? null : root.look.style !== "none" ? ground : root.floats ? root.backdrop : null);
                item.plated = Qt.binding(() => root.look.style !== "none");
            }
        }
    }
    Loader { // On the panel of the gallery the usual ink is right
        anchors.fill: parent
        active: root.floats && root.look.style === "none" && root.content !== null && !root.content.bare
        sourceComponent: WidgetInk { content: inside; picture: root.content?.picture ?? null; vivid: root.content?.vivid ?? [] }
    }
}
