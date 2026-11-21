import qs.kit
import qs.services
import QtQuick

Item {
    id: root
    readonly property bool untouched: TimerService.pomodoroSecondsLeft === TimerService.focusTime
    function two(n: real): string { return Math.floor(n).toString().padStart(2, "0"); }

    Column {
        anchors.centerIn: parent
        spacing: 12

        Item {
            id: dial
            readonly property real part: TimerService.pomodoroSecondsLeft / Math.max(1, TimerService.pomodoroLapDuration)
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.max(120, Math.min(180, root.height - controls.height - 20))
            height: width
            Accessible.role: Accessible.ProgressBar
            Accessible.name: `${phase.text}, ${clock.text}`
            SProgressRing { anchors.fill: parent; thickness: 6; color: Theme.track }
            SProgressRing {
                anchors.fill: parent
                thickness: 6
                sweep: 360 * Math.max(0, Math.min(1, dial.part))
                color: TimerService.pomodoroBreak ? Theme.green : Theme.accent
                Behavior on sweep { NumberAnimation { duration: Theme.duration(300); easing.type: Easing.OutCubic } }
            }
            Column {
                anchors.centerIn: parent
                SText {
                    id: clock
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: `${root.two(TimerService.pomodoroSecondsLeft / 60)}:${root.two(TimerService.pomodoroSecondsLeft % 60)}`
                    font { pixelSize: 38 * Theme.textScale; features: ({ tnum: 1 }) }
                }
                SText {
                    id: phase
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: TimerService.pomodoroLongBreak ? Translation.tr("Long break") : TimerService.pomodoroBreak ? Translation.tr("Break") : Translation.tr("Focus")
                    level: "secondary"
                }
            }
            Rectangle { // Number of the cycle
                anchors { right: parent.right; bottom: parent.bottom }
                width: 32
                height: 32
                radius: width / 2
                color: Theme.fill
                SText { anchors.centerIn: parent; text: TimerService.pomodoroCycle + 1; font.features: ({ tnum: 1 }) }
            }
        }
        Row {
            id: controls
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            SButton {
                width: Math.max(96, implicitWidth)
                controlSize: "large"
                borderShape: "capsule"
                buttonStyle: TimerService.pomodoroRunning ? "bordered" : "borderedProminent"
                text: TimerService.pomodoroRunning ? Translation.tr("Pause") : root.untouched ? Translation.tr("Start") : Translation.tr("Resume")
                onTriggered: TimerService.togglePomodoro()
            }
            SButton {
                width: Math.max(96, implicitWidth)
                controlSize: "large"
                borderShape: "capsule"
                text: Translation.tr("Reset")
                intent: "destructive"
                enabled: TimerService.pomodoroSecondsLeft < TimerService.pomodoroLapDuration || TimerService.pomodoroCycle > 0 || TimerService.pomodoroBreak
                onTriggered: TimerService.resetPomodoro()
            }
        }
    }
}
