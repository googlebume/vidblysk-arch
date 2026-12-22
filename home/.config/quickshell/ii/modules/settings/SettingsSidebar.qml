pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * Sidebar of the Settings window in the Apple design.
 */
Rectangle {
    id: root
    required property var pages
    required property int currentPage
    property bool windowActive: true
    signal pageSelected(int index)
    signal closeRequested()

    implicitWidth: 215
    radius: Appearance.rounding.windowRounding - 8 // Concentric with the window: it's inset by 8
    color: Appearance.colors.colLayer1
    border.width: 1
    border.color: Appearance.colors.colSeparator

    WindowControls {
        id: windowControls
        visible: Config.options.windows.showTitlebar
        x: 8
        y: 6
        windowActive: root.windowActive
        onCloseRequested: root.closeRequested()
    }

    Control { // One tab stop, arrows move the selection
        id: pageList
        anchors {
            top: windowControls.visible ? windowControls.bottom : parent.top
            topMargin: windowControls.visible ? 4 : 8
            left: parent.left
            right: parent.right
            bottom: configFileButton.top
            bottomMargin: 6
        }
        focus: true
        focusPolicy: Qt.TabFocus
        Accessible.role: Accessible.List
        Accessible.name: Translation.tr("Settings")

        function select(index) {
            root.pageSelected(Math.max(0, Math.min(root.pages.length - 1, index)));
            pageList.focusReason = Qt.TabFocusReason; // Shows the ring once the keyboard is in use
        }
        Keys.onUpPressed: select(root.currentPage - 1)
        Keys.onDownPressed: select(root.currentPage + 1)
        Keys.onPressed: event => {
            if (event.modifiers !== Qt.NoModifier || (event.key !== Qt.Key_Home && event.key !== Qt.Key_End)) return;
            select(event.key === Qt.Key_Home ? 0 : root.pages.length - 1);
            event.accepted = true;
        }

        contentItem: ListView {
            clip: true
            model: root.pages
            currentIndex: root.currentPage
            keyNavigationEnabled: false
            highlightFollowsCurrentItem: false
            boundsBehavior: Flickable.StopAtBounds
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

            delegate: Item {
                id: row
                required property int index
                required property var modelData
                readonly property bool selected: root.currentPage === index
                readonly property bool emphasized: selected && root.windowActive // Gray in an inactive window
                width: ListView.view.width
                height: 32
                Accessible.role: Accessible.ListItem
                Accessible.name: modelData.name
                Accessible.selected: selected

                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    anchors.topMargin: 1
                    anchors.bottomMargin: 1
                    radius: Appearance.rounding.verysmall
                    color: row.emphasized ? Appearance.colors.colPrimary
                        : row.selected ? Appearance.colors.colFillActive
                        : rowMouse.pressed ? Appearance.colors.colLayer1Active
                        : rowMouse.containsMouse ? Appearance.colors.colLayer1Hover : "transparent"

                    Rectangle { // Focus ring, inside so that the list doesn't clip it
                        visible: row.selected && pageList.visualFocus
                        anchors.fill: parent
                        anchors.margins: 2
                        radius: parent.radius - 2
                        color: "transparent"
                        border.width: 2
                        border.color: row.emphasized ? Appearance.colors.colOnPrimary : Appearance.colors.colPrimary
                    }

                    Rectangle {
                        id: tile
                        anchors.verticalCenter: parent.verticalCenter
                        x: 6
                        width: 22
                        height: 22
                        radius: 6
                        color: AppleDesign.accents[row.modelData.tile][0]

                        MaterialSymbol {
                            anchors.centerIn: parent
                            rotation: row.modelData.iconRotation ?? 0
                            text: row.modelData.icon
                            iconSize: 16
                            fill: 1
                            color: "#ffffff"
                        }
                    }
                    StyledText {
                        anchors {
                            left: tile.right
                            leftMargin: 8
                            right: parent.right
                            rightMargin: 6
                            verticalCenter: parent.verticalCenter
                        }
                        elide: Text.ElideRight
                        text: row.modelData.name
                        color: row.emphasized ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer1
                    }
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onPressed: {
                        pageList.forceActiveFocus(Qt.MouseFocusReason);
                        pageList.focusReason = Qt.MouseFocusReason;
                        root.pageSelected(row.index);
                    }
                }
            }
        }
    }

    RippleButton {
        id: configFileButton
        property bool justCopied: false
        readonly property string filePath: FileUtils.trimFileProtocol(`${Directories.config}/illogical-impulse/config.json`)
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: 8
        }
        implicitHeight: 32
        padding: 0
        buttonRadius: Appearance.rounding.verysmall
        onClicked: Launch.open(`file://${filePath}`)
        altAction: () => {
            Quickshell.clipboardText = filePath;
            justCopied = true;
            revertTextTimer.restart();
        }

        contentItem: Item {
            MaterialSymbol {
                id: configFileIcon
                anchors.verticalCenter: parent.verticalCenter
                x: 9
                text: configFileButton.justCopied ? "check" : "edit_document"
                iconSize: 16
                color: Appearance.colors.colSubtext
            }
            StyledText {
                anchors {
                    left: configFileIcon.right
                    leftMargin: 11
                    right: parent.right
                    rightMargin: 6
                    verticalCenter: parent.verticalCenter
                }
                elide: Text.ElideRight
                text: configFileButton.justCopied ? Translation.tr("Path copied") : Translation.tr("Config file")
                color: Appearance.colors.colSubtext
            }
        }

        Timer {
            id: revertTextTimer
            interval: 1500
            onTriggered: configFileButton.justCopied = false
        }
        StyledToolTip {
            text: Translation.tr("Open the shell config file\nAlternatively right-click to copy path")
        }
    }
}
