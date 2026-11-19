pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import qs.modules.common
import qs.kit

Item {
    id: root
    required property real regionX
    required property real regionY
    required property real regionWidth
    required property real regionHeight
    required property real mouseX
    required property real mouseY
    required property color color
    required property color overlayColor
    property bool showAimLines: Config.options.regionSelector.rect.showAimLines
    property bool breathingBorderOnly: false // While recording: only the outline, and it lies outside of the picture
    readonly property bool selecting: !breathingBorderOnly
    readonly property bool hasRegion: regionWidth > 0 && regionHeight > 0

    // Darkens the screen around the region
    Rectangle {
        visible: root.selecting
        x: root.regionX - border.width
        y: root.regionY - border.width
        width: root.regionWidth + border.width * 2
        height: root.regionHeight + border.width * 2
        color: "transparent"
        border.color: root.overlayColor
        border.width: Math.max(root.width, root.height)
    }

    // Coordinate lines
    Rectangle {
        visible: root.showAimLines && root.selecting
        opacity: 0.2
        x: root.mouseX
        width: 1
        height: root.height
        color: root.color
    }
    Rectangle {
        visible: root.showAimLines && root.selecting
        opacity: 0.2
        y: root.mouseY
        width: root.width
        height: 1
        color: root.color
    }

    Item {
        id: outline
        x: Math.round(root.regionX) - 1
        y: Math.round(root.regionY) - 1
        width: Math.round(root.regionWidth) + 2
        height: Math.round(root.regionHeight) + 2
        visible: root.hasRegion

        Shape { // Lines of a few points. A Canvas made a picture of the region in memory for every step of the pointer
            anchors.fill: parent
            opacity: 0.9
            ShapePath {
                strokeWidth: 1
                strokeColor: root.color
                fillColor: "transparent"
                strokeStyle: ShapePath.DashLine
                dashPattern: [8, 4]
                PathRectangle { x: 0.5; y: 0.5; width: outline.width - 1; height: outline.height - 1 }
            }
        }
        Repeater {
            model: root.selecting && outline.width > 24 && outline.height > 24 ? 4 : 0
            Rectangle { // Handles
                required property int index
                x: (index % 2 ? outline.width : 0) - width / 2
                y: (index > 1 ? outline.height : 0) - height / 2
                width: 9
                height: width
                radius: width / 2
                color: root.color
                border.width: 1
                border.color: Theme.shadow
            }
        }
    }

    Rectangle {
        visible: root.selecting && root.hasRegion
        x: Math.max(8, Math.min(root.width - width - 8, outline.x + outline.width - width))
        y: Math.min(root.height - height - 8, outline.y + outline.height + 10)
        width: size.implicitWidth + 16
        height: size.implicitHeight + 8
        radius: Math.min(Theme.radius.small, height / 2)
        color: Qt.alpha(Theme.raisedBg, Theme.reduceTransparency || Theme.increaseContrast ? 1 : 0.85)
        SText {
            id: size
            anchors.centerIn: parent
            text: `${Math.round(root.regionWidth)} × ${Math.round(root.regionHeight)}`
            style: "callout"
            font.features: ({ tnum: 1 })
        }
    }
}
