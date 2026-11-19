import qs.kit
import qs.modules.ii.wallpaperSelector
import QtQuick

/** A picture in a thin frame. */
Rectangle {
    id: root
    property string path
    signal broken
    radius: Theme.radius.card
    color: Theme.raisedBg
    border.width: 1
    border.color: Theme.controlBorder
    Image {
        id: picture
        visible: false // The round one shows it
        asynchronous: true
        cache: false
        source: QuickLook.urlOf(root.path)
        sourceSize: Qt.size(480, 480)
        fillMode: Image.PreserveAspectFit
        onStatusChanged: if (status === Image.Error) root.broken()
    }
    RoundedImage {
        anchors { fill: parent; margins: 3 }
        source: picture
        radius: Theme.concentric(root.radius, 3)
    }
}
