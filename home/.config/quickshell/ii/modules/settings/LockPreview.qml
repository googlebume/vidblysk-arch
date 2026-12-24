import QtQuick
import QtQuick.Window
import Qt5Compat.GraphicalEffects
import qs.services
import qs.modules.common
import qs.modules.common.panels.lock
import qs.modules.ii.background
import qs.modules.ii.background.widgets.clock
import qs.modules.ii.lock
import qs.kit

/** The lock screen as it will be, made of the same parts and small. A clock at a place of its own can be dragged. */
Item {
    id: root
    readonly property real ratio: width / Math.max(1, Screen.width)
    implicitHeight: Math.round(Screen.height * ratio)
    readonly property real radius: Theme.radius.control
    readonly property var screen: ({ name: Screen.name, width: Screen.width, height: Screen.height })
    readonly property LockClockZone zone: LockClockZone { screenName: root.screen.name; clock: clock }
    Accessible.role: Accessible.Graphic
    Accessible.name: Translation.tr("Preview of the lock screen")

    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: Rectangle {
                width: root.width
                height: root.height
                radius: root.radius
            }
        }
        Item {
            width: Screen.width
            height: Screen.height
            scale: root.ratio
            transformOrigin: Item.TopLeft
            layer.enabled: true // The letters are drawn for their full size
            layer.smooth: true
            layer.mipmap: true
    
            WallpaperPreview {
                id: wallpaper
                anchors.fill: parent
                picture: LockLook.kind === "picture" ? LockLook.picture : ""
                visible: !backdrop.covers
            }
            LockBackdrop {
                id: backdrop
                anchors.fill: parent
                wallpaper: wallpaper
                small: true
            }
            ClockWidget {
                id: clock
                visible: look !== "none"
                locked: true
                screenWidth: Screen.width
                screenHeight: Screen.height
                scaledScreenWidth: Screen.width
                scaledScreenHeight: Screen.height
                wallpaperScale: 1
            }
            Repeater { // Only where they are: their content would read the network and the system in this process too
                readonly property var places: LockWidgets.placesOn(root.screen)
                model: Object.keys(places)
                Rectangle {
                    required property string modelData
                    readonly property var entry: LockWidgets.known[modelData] ?? null
                    readonly property var place: LockWidgets.placesOn(root.screen)[modelData] ?? null
                    readonly property rect box: entry && place ? LockWidgets.boxOf(root.screen, LockWidgets.shownExtent(entry, place), place) : Qt.rect(0, 0, 0, 0)
                    x: box.x
                    y: box.y
                    width: box.width
                    height: box.height
                    radius: Theme.radius.sheet
                    color: Qt.alpha(Theme.raisedBg, LockWidgets.saved.style === "none" ? 0 : 0.75)
                    border { width: 2; color: Qt.alpha(Theme.label, 0.25) }
                    SIcon { anchors.centerIn: parent; name: LockWidgets.types[parent.entry?.type]?.icon ?? ""; size: 56; filled: true; color: Theme.label2 }
                }
            }
            LockSurface {
                anchors.fill: parent
                enabled: false
                preview: true
                context: LockContext {}
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.width: 1
        border.color: Theme.separator
    }
}
