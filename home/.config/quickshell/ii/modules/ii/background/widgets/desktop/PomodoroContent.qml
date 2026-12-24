pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.kit
import qs.modules.common
import QtQuick

/** Minutes left of the pomodoro. In the medium size also when it ends, what comes next and a button to reset. No seconds: TimerService counts them, here only whole minutes change. */
WidgetContent {
    id: root
    readonly property int minutes: Math.ceil(TimerService.pomodoroSecondsLeft / 60)
    readonly property int whole: Math.max(1, Math.ceil(TimerService.pomodoroLapDuration / 60))
    readonly property bool running: TimerService.pomodoroRunning
    readonly property bool begun: TimerService.pomodoroSecondsLeft < TimerService.pomodoroLapDuration
    readonly property bool touched: begun || TimerService.pomodoroCycle > 0 || TimerService.pomodoroBreak
    readonly property bool medium: size === "medium"
    readonly property bool showRound: options.round
    readonly property string phase: TimerService.pomodoroLongBreak ? Translation.tr("Long break") : TimerService.pomodoroBreak ? Translation.tr("Break") : Translation.tr("Focus")
    readonly property string action: running ? Translation.tr("Pause") : begun ? Translation.tr("Resume") : Translation.tr("Start")
    readonly property string roundText: Translation.tr("Round %1 of %2").arg(TimerService.pomodoroCycle + 1).arg(TimerService.cyclesBeforeLongBreak)
    readonly property string next: {
        if (TimerService.pomodoroBreak) return Translation.tr("Next: focus, %1 min").arg(Math.round(TimerService.focusTime / 60));
        if (TimerService.pomodoroCycle + 1 === TimerService.cyclesBeforeLongBreak) return Translation.tr("Next: long break, %1 min").arg(Math.round(TimerService.longBreakTime / 60));
        return Translation.tr("Next: break, %1 min").arg(Math.round(TimerService.breakTime / 60));
    }

    summary: [phase, Translation.tr("%1 min").arg(minutes), running ? "" : begun ? Translation.tr("Paused") : "", showRound ? roundText : ""].filter(t => t).join(", ")
    clickable: true
    onClicked: {
        Persistent.states.sidebar.bottomGroup.tab = 2; // The timer in BottomWidgetGroup.qml
        Persistent.states.sidebar.bottomGroup.collapsed = false;
        GlobalStates.sidebarRightOpen = true;
    }

    SText {
        id: title
        anchors { left: root.medium ? dial.right : parent.left; leftMargin: root.medium ? root.margin : 0; right: root.medium || !round.visible ? parent.right : round.left; rightMargin: !root.medium && round.visible ? 6 : 0 }
        text: root.phase
        style: "title3"
        emphasized: true
        elide: Text.ElideRight
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: root.smallText
    }
    SText { // In the medium size it is written out
        id: round
        visible: root.showRound && !root.medium
        anchors { right: parent.right; baseline: title.baseline }
        text: `${TimerService.pomodoroCycle + 1}/${TimerService.cyclesBeforeLongBreak}`
        color: root.secondary
        font.features: ({ tnum: 1 })
    }
    WidgetIndicator {
        id: dial
        shape: root.options.shape
        glass: root.options.glass
        widget: root
        animates: root.options.glass
        y: root.medium ? (root.height - height) / 2 : root.height - height
        label: `${root.phase}, ${Translation.tr("%1 min").arg(root.minutes)}`
        value: Math.min(1, root.minutes / root.whole)
        tint: TimerService.pomodoroBreak ? Theme.green : Theme.accent
        Column {
            anchors.centerIn: parent
            SNumericText { anchors.horizontalCenter: parent.horizontalCenter; text: root.minutes; value: root.minutes }
            SText { anchors.horizontalCenter: parent.horizontalCenter; text: Translation.tr("min"); font.pixelSize: root.smallText; color: root.secondary }
        }
    }
    Loader {
        active: !root.medium && !root.readOnly
        anchors { right: parent.right; bottom: parent.bottom }
        sourceComponent: MouseArea {
            implicitWidth: toggle.width
            implicitHeight: toggle.height
            WidgetButton {
                id: toggle
                main: true
                icon: root.running ? "pause" : "play_arrow"
                label: root.action
                onClicked: if (!quick.held) TimerService.togglePomodoro()
                WidgetMenuSpot { id: quick; anchors.fill: parent; widget: root; kind: "pomodoro"; control: toggle }
            }
        }
    }
    Loader {
        active: root.medium
        anchors { left: title.left; right: parent.right; top: title.bottom; topMargin: Math.round(2 * Theme.textScale); bottom: parent.bottom }
        sourceComponent: Item {
            Column {
                width: parent.width
                spacing: Math.round(2 * Theme.textScale)
                component Line: SText { width: parent.width; font.pixelSize: root.smallText; color: root.secondary; elide: Text.ElideRight }
                Line { visible: root.showRound; text: root.roundText }
                Line { // The start is moved by each pause, so the end stays right
                    visible: root.running || root.begun
                    text: root.running ? Translation.tr("Until %1").arg(Qt.locale().toString(new Date((Persistent.states.timer.pomodoro.start + TimerService.pomodoroLapDuration) * 1000), Config.options.time.format)) : Translation.tr("Paused")
                }
                Line { text: root.next }
            }
            MouseArea { // A disabled button lets the press through, and it would open the sidebar
                visible: !root.readOnly
                anchors.bottom: parent.bottom
                width: buttons.width
                height: buttons.height
                WidgetMenuSpot { anchors.fill: parent; widget: root; kind: "pomodoro" } // How long each part is
                Row {
                    id: buttons
                    spacing: 8
                    SButton {
                        borderShape: "capsule"
                        buttonStyle: root.running ? "bordered" : "borderedProminent"
                        text: root.action
                        onTriggered: TimerService.togglePomodoro()
                    }
                    SButton {
                        borderShape: "capsule"
                        text: Translation.tr("Reset")
                        intent: "destructive"
                        enabled: root.touched
                        onTriggered: TimerService.resetPomodoro()
                    }
                }
            }
        }
    }
}
