import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick

/** A cell of the grid: the picture or the icon of a file, its name. The grid keeps the keyboard. */
SControl {
    id: root
    required property var fileModelData
    property bool useThumbnail: Images.isValidImageByName(fileModelData.fileName)
    property bool selected: false // Under the keyboard
    property bool current: false // It is on the desktop now
    property real margins: Appearance.sizes.wallpaperSelectorItemMargins
    property real padding: Appearance.sizes.wallpaperSelectorItemPadding
    readonly property Item picture: loader.item?.face ?? null // null for a folder
    signal activated()

    focusable: false
    acceptedButtons: Qt.LeftButton
    role: Accessible.ListItem
    label: fileModelData.fileName
    Accessible.selected: selected
    onClicked: root.activated()

    Rectangle {
        id: background
        anchors { fill: parent; margins: root.margins }
        radius: Theme.radius.card
        color: root.selected ? Theme.accent : root.down ? Theme.fillPressed : root.hovered ? Theme.fillHover : root.current ? Theme.fill : Qt.alpha(Theme.fill, 0)
        Behavior on color { SFade {} }
        border.width: root.current && !root.selected ? 2 : 0
        border.color: Theme.accent

        Item {
            id: face
            anchors { left: parent.left; right: parent.right; top: parent.top; bottom: name.top; margins: root.padding; bottomMargin: 4 }
            Loader {
                id: loader
                anchors.fill: parent
                active: root.useThumbnail
                sourceComponent: Item {
                    readonly property alias face: picture
                    ThumbnailImage {
                        id: thumbnail
                        anchors.fill: parent
                        visible: false // The round picture below shows it
                        generateThumbnail: false
                        sourcePath: root.fileModelData.filePath
                        cache: false
                        fillMode: Image.PreserveAspectCrop

                        function reload(): void {
                            if (status !== Image.Error) return;
                            source = "";
                            source = thumbnailPath;
                        }
                        Connections {
                            target: Wallpapers
                            function onThumbnailGenerated(directory) {
                                if (FileUtils.parentDirectory(thumbnail.sourcePath) === FileUtils.trimFileProtocol(directory)) thumbnail.reload();
                            }
                            function onThumbnailGeneratedFile(filePath) {
                                if (Qt.resolvedUrl(thumbnail.sourcePath) === Qt.resolvedUrl(filePath)) thumbnail.reload();
                            }
                        }
                    }
                    Rectangle {
                        anchors.fill: parent
                        visible: thumbnail.status !== Image.Ready
                        radius: picture.radius
                        color: Theme.fill
                        SIcon { anchors.centerIn: parent; name: "image"; size: 28; color: Theme.label3 }
                    }
                    RoundedImage {
                        id: picture
                        anchors.fill: parent
                        source: thumbnail
                        radius: Math.max(Theme.radius.small, Theme.concentric(background.radius, root.padding))
                    }
                }
            }
            Loader {
                active: !root.useThumbnail
                anchors.fill: parent
                sourceComponent: DirectoryIcon { fileModelData: root.fileModelData }
            }
        }
        SText {
            id: name
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 10; rightMargin: 10; bottomMargin: root.padding }
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideMiddle
            style: "callout"
            color: root.selected ? Theme.accentInk : Theme.label
            text: root.fileModelData.fileName
        }
    }
}
