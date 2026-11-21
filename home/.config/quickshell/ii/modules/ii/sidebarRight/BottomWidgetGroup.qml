pragma ComponentBehavior: Bound
import qs
import qs.kit
import qs.modules.common
import qs.services
import qs.modules.ii.sidebarRight.calendar
import qs.modules.ii.sidebarRight.todo
import qs.modules.ii.sidebarRight.pomodoro
import QtQuick

/** Calendar, tasks and timers with a list of tabs on the left. Folds into one line. */
Rectangle {
    id: root
    property real outerRadius: 0 // Of the panel, `gap` around this surface
    property real gap: 0
    readonly property int selectedTab: Persistent.states.sidebar.bottomGroup.tab
    readonly property bool collapsed: Persistent.states.sidebar.bottomGroup.collapsed
    readonly property var tabs: [
        { type: "calendar", name: Translation.tr("Calendar"), icon: "calendar_month", page: calendarPage },
        { type: "todo", name: Translation.tr("Tasks"), icon: "done_outline", page: todoPage },
        { type: "timer", name: Translation.tr("Timer"), icon: "schedule", page: timerPage },
    ]
    property bool wanted: false // Nothing inside is built before the first opening
    readonly property bool opened: GlobalStates.sidebarRightOpen
    onOpenedChanged: if (opened) wanted = true
    Component.onCompleted: if (opened) wanted = true

    radius: Theme.concentric(outerRadius, gap)
    color: Theme.fill2
    border { width: Theme.increaseContrast ? 1 : 0; color: Theme.controlBorder }
    readonly property bool narrow: width < 340 // The tabs show only icons, the page needs the room
    clip: true
    implicitHeight: collapsed ? 44 : 300
    Behavior on implicitHeight { SSpring { response: 0.4; epsilon: 0.5 } }

    function setCollapsed(state: bool): void {
        Persistent.states.sidebar.bottomGroup.collapsed = state;
        (state ? unfold : fold).forceActiveFocus(Qt.OtherFocusReason);
    }
    function setTab(index: int): void {
        Persistent.states.sidebar.bottomGroup.tab = Math.max(0, Math.min(tabs.length - 1, index));
    }
    Keys.forwardTo: [page.item] // Its keys work from the list of tabs too
    Keys.onPressed: event => {
        const by = event.key === Qt.Key_PageDown ? 1 : event.key === Qt.Key_PageUp ? -1 : 0;
        if (!by || event.modifiers !== Qt.ControlModifier) return;
        setTab(selectedTab + by);
        event.accepted = true;
    }

    Component { id: calendarPage; CalendarWidget {} }
    Component { id: todoPage; TodoWidget {} }
    Component { id: timerPage; PomodoroWidget {} }

    Item { // Folded
        width: parent.width
        height: 44
        opacity: root.collapsed ? 1 : 0
        visible: opacity > 0
        enabled: root.collapsed
        Behavior on opacity { NumberAnimation { duration: Theme.duration(200) } }
        FoldButton { id: unfold; x: 8; y: 8; icon: "keyboard_arrow_up"; label: Translation.tr("Expand"); onTriggered: root.setCollapsed(false) }
        SText {
            x: 48
            width: parent.width - x - 12
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: Translation.tr("%1   •   Tasks: %2").arg(DateTime.collapsedCalendarFormat).arg(Todo.list.filter(task => !task.done).length)
        }
    }

    Item { // Unfolded
        width: parent.width
        height: 300
        opacity: root.collapsed ? 0 : 1
        visible: opacity > 0
        enabled: !root.collapsed
        Behavior on opacity { NumberAnimation { duration: Theme.duration(200) } }

        FoldButton { id: fold; x: 8; y: 8; icon: "keyboard_arrow_down"; label: Translation.tr("Collapse"); onTriggered: root.setCollapsed(true) }
        Column {
            x: 8
            y: 44
            width: root.narrow ? 34 : 118
            spacing: 2
            Accessible.role: Accessible.PageTabList
            Repeater {
                id: rows
                model: root.tabs
                SControl { // Row of a List(.sidebar)
                    id: row
                    required property int index
                    required property var modelData
                    readonly property bool chosen: root.selectedTab === index
                    width: parent.width
                    height: 34
                    label: modelData.name
                    role: Accessible.PageTab
                    Accessible.selected: chosen
                    onPressed: root.setTab(index)
                    Keys.onDownPressed: rows.itemAt(index + 1)?.forceActiveFocus(Qt.TabFocusReason)
                    Keys.onUpPressed: rows.itemAt(index - 1)?.forceActiveFocus(Qt.TabFocusReason)
                    plate: Rectangle {
                        parent: row
                        anchors.fill: parent
                        radius: Theme.radius.control
                        color: row.down ? Theme.fillPressed : row.chosen ? Theme.fillHover : row.hovered ? Theme.fill2 : Qt.alpha(Theme.fill2, 0)
                        Behavior on color { enabled: !row.down; SFade {} }
                        SFocusRing { shown: row.focusVisible; gap: -2 }
                    }
                    SIcon { x: 8; anchors.verticalCenter: parent.verticalCenter; name: row.modelData.icon; size: 18; color: Theme.accent }
                    SText { visible: !root.narrow; x: 32; width: parent.width - x - 4; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.name; elide: Text.ElideRight; emphasized: row.chosen }
                    Loader { active: root.narrow && row.hovered; sourceComponent: SHelpTag { target: row; text: row.modelData.name } }
                }
            }
        }
        Loader {
            id: page
            property int last: root.selectedTab
            property real shift: 0
            x: root.narrow ? 54 : 138
            y: 10 + shift
            width: parent.width - x - 10
            height: 280
            active: root.wanted && !root.collapsed
            sourceComponent: root.tabs[root.selectedTab]?.page
            onSourceComponentChanged: {
                shift = Theme.reduceMotion ? 0 : root.selectedTab > last ? 10 : -10;
                last = root.selectedTab;
                appear.restart();
            }
            ParallelAnimation {
                id: appear
                NumberAnimation { target: page; property: "opacity"; from: 0; to: 1; duration: Theme.duration(200) }
                NumberAnimation { target: page; property: "shift"; to: 0; duration: Theme.duration(260); easing.type: Easing.OutCubic }
            }
        }
    }

    component FoldButton: SButton {
        width: 28
        height: 28
        borderShape: "circle"
        buttonStyle: "borderless"
    }
}
