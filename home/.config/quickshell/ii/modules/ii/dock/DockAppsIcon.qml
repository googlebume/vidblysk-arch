import QtQuick
import Quickshell

// "Apps": a grid of white tiles on blue. One texture at the size of the tile, like the other icons
Image {
    anchors.fill: parent
    source: Quickshell.shellPath("assets/icons/launchpad.svg")
    sourceSize: Qt.size(width, height)
    fillMode: Image.PreserveAspectFit
    mipmap: true
}
