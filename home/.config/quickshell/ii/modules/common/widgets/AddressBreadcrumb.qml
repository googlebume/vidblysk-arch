import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

ListView {
    id: root
    required property var directory
    property var breadcrumbDirectory: ""
    Component.onCompleted: breadcrumbDirectory = directory;
    onDirectoryChanged: {
        if (breadcrumbDirectory.startsWith(directory)) return;
        breadcrumbDirectory = directory
    }

    signal navigateToDirectory(string path)

    orientation: ListView.Horizontal
    clip: true
    spacing: 0

    model: breadcrumbDirectory.split("/")
    delegate: pathItem

    // Path control of macOS: names with chevrons between them
    Component {
        id: pathItem
        RippleButton {
            id: pathButton
            required property string modelData
            required property int index
            readonly property bool current: root.directory.trim() === "/" ? index === 0 : index === root.directory.split("/").length - 1
            height: ListView.view.height
            horizontalPadding: 6
            buttonRadius: Appearance.rounding.verysmall
            onClicked: root.navigateToDirectory(root.breadcrumbDirectory.split("/").slice(0, index + 1).join("/"))
            contentItem: Row {
                spacing: 6
                MaterialSymbol {
                    visible: pathButton.index > 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: "chevron_right"
                    iconSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colSubtext
                }
                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: pathButton.index === 0 ? "/" : pathButton.modelData
                    font.variableAxes: pathButton.current ? Appearance.font.variableAxes.title : Appearance.font.variableAxes.main
                    color: pathButton.current ? Appearance.colors.colOnLayer2 : Appearance.colors.colSubtext
                }
            }
        }
    }
}
