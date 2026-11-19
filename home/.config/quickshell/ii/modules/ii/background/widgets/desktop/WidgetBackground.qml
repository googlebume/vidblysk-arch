import qs.kit
import qs.modules.common
import qs.modules.common.widgets
import QtQuick

/** What a widget stands on, by the settings for all widgets. The same for a widget on the desktop, a sample in the gallery and one under the pointer. */
Loader {
    id: root
    property bool shown: true
    property Item backdrop: null // The wallpaper, or null when the background has to be solid
    property WallpaperBlur blur: null
    required property var look // DesktopWidgets.lookOf
    property real radius: 0
    property bool shadow: true
    property bool edge: false // Without a background: where the widget ends, while it is pointed at or edited

    sourceComponent: !shown || look.style === "none" ? outline : look.style === "clear" ? glass : material
    Component {
        id: outline
        Item {
            opacity: root.edge ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
            Rectangle { anchors { fill: parent; margins: -1 } radius: root.radius + 1; color: "transparent"; border { width: 3; color: Qt.rgba(0, 0, 0, 0.3) } } // Seen on a bright and on a dark picture
            Rectangle { anchors.fill: parent; radius: root.radius; color: "transparent"; border { width: 1; color: Qt.rgba(1, 1, 1, 0.9) } }
        }
    }
    Component {
        id: material
        Item {
            StyledRectangularShadow { target: plate; visible: root.shadow }
            WidgetPlate {
                id: plate
                anchors.fill: parent
                radius: root.radius
                backdrop: Theme.reduceTransparency || Theme.increaseContrast ? null : root.backdrop
                blur: root.blur
                level: root.look.blur
                transparency: root.look.transparency
            }
        }
    }
    Component {
        id: glass
        SGlass {
            variant: "clear"
            opaque: true
            radius: root.radius
            backdrop: root.backdrop
            shadow: root.shadow && Appearance.shadowsEnabled
            blurRadius: root.look.blur * 0.64 / Math.max(0.01, Theme.glassBlur * 0.75) // It multiplies by them, and the widgets have a level of their own
            readonly property color paper: Theme.dark ? Qt.darker(Theme.raisedBg, 1.7) : Theme.raisedBg // Alone it is too clear for text over a bright or a busy picture
            readonly property real fill: 1 - root.look.transparency / 100
            readonly property real most: 0.62 // The densest tint of clear glass, the rest lies over it
            tint: solid || !root.backdrop ? "transparent" : Qt.alpha(paper, Math.min(1, fill / most))
            Rectangle {
                anchors.fill: parent
                visible: parent.real && parent.fill > parent.most
                radius: parent.radius
                color: Qt.alpha(parent.paper, Math.max(0, 1 - (1 - parent.fill) / (1 - parent.most)))
            }
        }
    }
}
