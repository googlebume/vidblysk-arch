import QtQuick

Rectangle {
    color: "transparent" // Every toggle is its own module

    signal openDialog(string name) // A `dialog` of SidebarRightContent
}
