import qs.services
import QtQuick
import Quickshell

/**
 * Icon of an app, always loaded in the biggest size. So a new size of the grid doesn't load it again, and the one
 * that Launchpad.qml loads ahead of time is the same one.
 */
Image {
    required property var entry
    readonly property string name: entry ? AppSearch.iconOf(entry) : ""
    readonly property string file: name.startsWith("/") ? name : AppSearch.iconFiles?.[name] ?? ""
    source: !name || !AppSearch.iconFiles ? "" : file ? `file://${encodeURI(file)}` : Quickshell.iconPath(name, "application-x-executable")
    sourceSize: Qt.size(AppSearch.iconFileSize, AppSearch.iconFileSize)
    asynchronous: file !== "" // Qt crashes when two threads read the icon theme
    mipmap: true
    fillMode: Image.PreserveAspectFit
}
