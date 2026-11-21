pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.kit
import qs.services
import qs.modules.ii.wallpaperSelector

/** The file of a message: its kind, its path, a preview of a picture. */
Rectangle {
    id: root

    signal remove()
    property bool canRemove: true
    property string filePath: ""
    property string mimeType: ""
    property real maxHeight: 200
    property real imageWidth: -1
    property real imageHeight: -1
    readonly property real factor: Math.min(1, maxHeight / imageHeight, (width - 20) / imageWidth)
    onFilePathChanged: refresh()
    visible: filePath !== ""

    function refresh() {
        root.mimeType = "";
        root.imageWidth = -1;
        root.imageHeight = -1;
        fileTypeProc.exec(["file", "-b", "--mime-type", filePath]);
    }

    Process {
        id: fileTypeProc
        command: ["file", "-b", "--mime-type", filePath]
        stdout: StdioCollector {
            onStreamFinished: {
                root.mimeType = this.text;
                if (root.mimeType.startsWith("image/"))
                    imageSizeProc.exec(["identify", "-format", "%wx%h", filePath]);
            }
        }
    }

    Process {
        id: imageSizeProc
        command: ["identify", "-format", "%wx%h", filePath]
        stdout: StdioCollector {
            onStreamFinished: {
                const dimensions = this.text.split("x");
                root.imageWidth = parseInt(dimensions[0]);
                root.imageHeight = parseInt(dimensions[1]);
            }
        }
    }

    radius: Theme.radius.control
    color: Theme.fill2
    implicitHeight: visible ? column.implicitHeight + 16 : 0
    height: implicitHeight

    Column {
        id: column
        x: 10
        y: 8
        width: parent.width - 20
        spacing: 8
        Item {
            width: parent.width
            height: Math.max(24, path.implicitHeight)
            SIcon {
                y: 2
                size: 20
                color: Theme.label2
                name: root.mimeType.startsWith("image/") ? "image" : root.mimeType.startsWith("audio/") ? "music_note" : root.mimeType.startsWith("video/") ? "movie"
                    : root.mimeType.startsWith("application/pdf") ? "picture_as_pdf" : root.mimeType.startsWith("text/") ? "description" : "file_present"
            }
            SText {
                id: path
                x: 28
                width: parent.width - x - (remove.visible ? 32 : 0)
                topPadding: 4
                style: "subheadline"
                font.family: Theme.monoFamily
                wrapMode: Text.WrapAnywhere
                text: root.filePath
            }
            SButton {
                id: remove
                visible: root.canRemove
                anchors.right: parent.right
                width: 24
                height: 24
                buttonStyle: "borderless"
                borderShape: "circle"
                icon: "close"
                intent: "destructive"
                label: Translation.tr("Remove")
                onTriggered: root.remove()
            }
        }
        RoundedImage {
            visible: root.imageWidth > 0 && root.imageHeight > 0
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.imageWidth * root.factor
            height: root.imageHeight * root.factor
            radius: Theme.radius.control
            source: Image {
                visible: false
                asynchronous: true
                source: root.imageWidth > 0 ? Qt.resolvedUrl(root.filePath) : ""
                sourceSize.width: Math.ceil(root.imageWidth * root.factor * 2)
            }
        }
    }
}
