import QtQuick

/**
 * TimelineView(schedule): content that depends on `date`. Nothing ticks while it is hidden or paused.
 * schedule: animation (every frame, not more often than `interval`), periodic (every `interval` seconds), everyMinute, explicit (`dates`)
 */
Item {
    id: root
    property string schedule: "periodic"
    property real interval: schedule === "animation" ? 0 : 1 // Seconds
    property bool paused: false
    property var dates: []
    property date date: new Date()
    readonly property real seconds: date.getTime() / 1000
    readonly property string cadence: schedule === "animation" ? "live" : schedule === "everyMinute" || interval >= 60 ? "minutes" : "seconds"
    readonly property bool ticking: visible && !paused
    default property alias content: holder.data
    implicitWidth: holder.childrenRect.width
    implicitHeight: holder.childrenRect.height
    signal tick

    function update(): void { date = new Date(); tick(); }
    function plan(): void {
        const now = Date.now();
        let next = -1;
        if (schedule === "explicit") next = dates.map(d => d.getTime()).filter(d => d > now).sort((a, b) => a - b)[0] ?? -1;
        else { const step = schedule === "everyMinute" ? 60000 : Math.max(16, interval * 1000); next = (Math.floor(now / step) + 1) * step; } // On the beat of the clock
        timer.stop();
        if (next < 0) return;
        timer.interval = Math.max(1, next - now);
        timer.start();
    }
    function restart(): void { timer.stop(); if (ticking && schedule !== "animation") { update(); plan(); } }
    onTickingChanged: restart()
    onScheduleChanged: restart()
    onIntervalChanged: restart()
    Component.onCompleted: restart()
    Timer { id: timer; onTriggered: { root.update(); root.plan(); } }
    FrameAnimation {
        property real waited: 0
        running: root.ticking && root.schedule === "animation"
        onTriggered: { waited += frameTime; if (waited >= root.interval) { waited = 0; root.update(); } }
    }
    Item { id: holder; anchors.fill: parent }
}
