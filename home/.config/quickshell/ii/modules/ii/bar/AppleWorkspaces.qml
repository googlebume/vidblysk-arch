pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.models
import qs.modules.common.widgets
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets

/**
 * Workspaces for the Apple menu bar: same interactions as Workspaces.qml, but plain
 * rectangles and icons instead of masks and offscreen layers.
 */
MouseArea {
    id: root
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(root.QsWindow.window?.screen)
    readonly property real cellWidth: 26
    readonly property int hoverIndex: containsMouse ? Math.max(0, Math.min(wsModel.shownCount - 1, Math.floor(mouseX / cellWidth))) : -1
    readonly property int activeIndex: (wsModel.activeWorkspace - 1) % wsModel.shownCount
    property bool showNumbers: false

    implicitWidth: cellWidth * wsModel.shownCount
    implicitHeight: 24
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.BackButton

    WorkspaceModel {
        id: wsModel
        monitor: root.monitor
    }

    onHoverIndexChanged: if (hoverIndex >= 0) hover.index = hoverIndex
    onEntered: hover.snap()
    onPressed: mouse => {
        if (mouse.button === Qt.LeftButton)
            Hyprland.dispatch(`hl.dsp.focus({workspace = ${wsModel.getWorkspaceIdAt(hoverIndex)}})`);
        else if (mouse.button === Qt.RightButton)
            GlobalStates.overviewOpen = !GlobalStates.overviewOpen;
        else
            Hyprland.dispatch(`hl.dsp.workspace.toggle_special("special")`);
    }
    onWheel: event => {
        if (event.angleDelta.y !== 0)
            Hyprland.dispatch(`hl.dsp.focus({workspace = "r${event.angleDelta.y < 0 ? "+" : "-"}1"})`);
    }

    // Holding Super shows the numbers
    Timer {
        id: superTimer
        interval: Config.options.bar.autoHide.showWhenPressingSuper.delay
        onTriggered: root.showNumbers = true
    }
    Connections {
        target: GlobalStates
        function onSuperDownChanged() {
            if (GlobalStates.superDown && Config.options.bar.autoHide.showWhenPressingSuper.enable) {
                superTimer.restart();
            } else {
                superTimer.stop();
                root.showNumbers = false;
            }
        }
        function onSuperReleaseMightTriggerChanged() {
            superTimer.stop();
        }
    }

    LiquidSelection { // Hover. Fades out in place, and under the active workspace, where its edge would show.
        id: hover
        property int index: 0
        target: Qt.rect(index * root.cellWidth, 0, root.cellWidth, root.implicitHeight)
        color: MenuBar.ink
        border.width: 0
        rim: false
        opacity: root.hoverIndex >= 0 && root.hoverIndex !== root.activeIndex ? 0.12 : 0
        Behavior on opacity { Pop {} }
    }
    LiquidSelection { // Active workspace. Flows to the next one like a drop.
        id: drop
        target: Qt.rect(root.activeIndex * root.cellWidth, 0, root.cellWidth, root.implicitHeight)
        pace: 0.8
        labels: cells
        color: Appearance.colors.colPrimaryGlass
        border.width: 0
    }

    Row {
        id: cells
        Repeater {
            model: wsModel.shownCount
            Item {
                id: cell
                required property int index
                readonly property int wsId: wsModel.getWorkspaceIdAt(index)
                readonly property bool active: index === root.activeIndex
                readonly property bool covered: drop.x + 4 <= x + width / 2 && drop.x + drop.width - 4 >= x + width / 2 // The drop is passing over it
                readonly property var biggestWindow: wsModel.biggestWindow[index]
                readonly property bool showNumber: root.showNumbers || (Config.options.bar.workspaces.alwaysShowNumbers && !showIcon)
                readonly property bool showIcon: !root.showNumbers && Config.options.bar.workspaces.showAppIcons && !!biggestWindow
                readonly property color contentColor: covered ? Appearance.colors.colOnPrimary : MenuBar.ink
                width: root.cellWidth
                height: root.implicitHeight

                Rectangle { // Empty or iconless workspace. Occupied ones are bigger, not only brighter.
                    visible: scale > 0
                    scale: cell.showNumber || cell.showIcon ? 0 : 1
                    anchors.centerIn: parent
                    width: cell.active ? 8 : wsModel.occupied[cell.index] ? 7 : 5
                    height: width
                    radius: width / 2
                    color: cell.contentColor
                    opacity: cell.covered || wsModel.occupied[cell.index] ? 1 : MenuBar.clear ? 0.75 : 0.5
                    Behavior on scale { Pop {} }
                    Behavior on width { Pop {} }
                }
                Loader {
                    active: cell.showIcon || scale > 0
                    scale: cell.showIcon ? 1 : 0
                    anchors.centerIn: parent
                    Behavior on scale { Pop {} }
                    sourceComponent: IconImage {
                        implicitSize: 18
                        asynchronous: false // Qt crashes when two threads read the icon theme
                        property string appClass
                        Binding on appClass { // Keeps the last icon while it shrinks away
                            when: !!cell.biggestWindow
                            value: cell.biggestWindow?.class ?? ""
                            restoreMode: Binding.RestoreNone
                        }
                        source: appClass ? Quickshell.iconPath(AppSearch.guessIcon(appClass), "image-missing") : ""
                    }
                }
                Loader {
                    active: cell.showNumber || scale > 0
                    scale: cell.showNumber ? 1 : 0
                    anchors.centerIn: parent
                    Behavior on scale { Pop {} }
                    sourceComponent: StyledText {
                        text: Config.options.bar.workspaces.numberMap[cell.wsId - 1] || cell.wsId
                        font.pixelSize: Appearance.font.pixelSize.smallie
                        color: cell.contentColor
                    }
                }
            }
        }
    }

    Loader { // Special workspace is open
        active: wsModel.specialWorkspaceActive && !!wsModel.specialWorkspace
        anchors.centerIn: parent
        sourceComponent: Rectangle {
            implicitWidth: specialText.implicitWidth + 24
            implicitHeight: root.implicitHeight
            radius: height / 2
            color: Appearance.colors.colPrimaryGlass
            StyledText {
                id: specialText
                anchors.centerIn: parent
                text: wsModel.specialWorkspaceName
                font.pixelSize: Appearance.font.pixelSize.smallie
                color: Appearance.colors.colOnPrimary
            }
        }
    }

    component Pop: NumberAnimation {
        duration: Appearance.reduceMotion ? 0 : Appearance.duration(220)
        easing.type: Easing.OutCubic
    }
}
