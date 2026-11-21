import qs.services
import qs.modules.ii.sidebarRight
import QtQuick

PagedTabs {
    id: root
    tabs: [{ name: Translation.tr("Pomodoro"), icon: "search_activity" }, { name: Translation.tr("Stopwatch"), icon: "timer" }]
    pages: [
        Component { PomodoroTimer {} },
        Component { Stopwatch {} }
    ]
    // Come here only when no button of the page took the key
    Keys.priority: Keys.AfterItem
    Keys.onSpacePressed: toggle()
    Keys.onPressed: event => {
        const by = event.key === Qt.Key_PageDown ? 1 : event.key === Qt.Key_PageUp ? -1 : 0;
        if (by && event.modifiers === Qt.NoModifier) step(by);
        else if (event.key === Qt.Key_S) toggle();
        else if (event.key === Qt.Key_R) currentIndex === 0 ? TimerService.resetPomodoro() : TimerService.stopwatchReset();
        else if (event.key === Qt.Key_L) TimerService.stopwatchRecordLap();
        else return;
        event.accepted = true;
    }
    function toggle(): void { currentIndex === 0 ? TimerService.togglePomodoro() : TimerService.toggleStopwatch(); }
}
