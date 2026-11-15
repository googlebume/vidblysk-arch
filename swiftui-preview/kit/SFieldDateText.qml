import QtQuick

/** Text(date, style:) and Text(timerInterval:countsDown:). dateStyle: date, time, relative, offset, timer. Updates itself while visible */
SText {
    id: root
    property date date: new Date()
    property string dateStyle: "time"
    property date until: date // For a countdown: the end of the interval
    property bool countsDown: false
    property bool paused: false
    property var dateLocale: Qt.locale()
    property real now: Date.now()
    font.features: ({ tnum: 1 })
    Timer {
        interval: 1000 - root.now % 1000 + 5 // Right after the second changes
        repeat: true
        triggeredOnStart: true
        running: root.visible && !root.paused && root.dateStyle !== "date"
        onTriggered: root.now = Date.now()
    }
    function plural(n: int, one: string, few: string, many: string): string {
        const d = n % 10, h = n % 100;
        return `${n} ${d === 1 && h !== 11 ? one : d >= 2 && d <= 4 && (h < 12 || h > 14) ? few : many}`;
    }
    function clock(s: real): string {
        const p = n => String(n).padStart(2, "0"), h = Math.floor(s / 3600), min = Math.floor(s / 60) % 60;
        return (h ? h + ":" + p(min) : min) + ":" + p(Math.floor(s) % 60);
    }
    function spell(s: real): string {
        const d = Math.floor(s / 86400), h = Math.floor(s / 3600), min = Math.floor(s / 60);
        if (d) return plural(d, Theme.tr("день"), Theme.tr("дні"), Theme.tr("днів"));
        if (h) return plural(h, Theme.tr("година"), Theme.tr("години"), Theme.tr("годин")) + (min % 60 ? ` ${min % 60} ${Theme.tr("хв")}` : "");
        return min ? `${min} ${Theme.tr("хв")} ${Math.floor(s) % 60} ${Theme.tr("с")}` : `${Math.floor(s)} ${Theme.tr("с")}`;
    }
    text: {
        const past = Math.round((now - date.getTime()) / 1000), s = Math.abs(past);
        if (dateStyle === "date") return date.toLocaleDateString(dateLocale, Locale.LongFormat);
        if (dateStyle === "relative") return spell(s);
        if (dateStyle === "offset") return (past < 0 ? "−" : "+") + spell(s);
        if (dateStyle === "timer") return clock(countsDown ? Math.max(0, Math.round((until.getTime() - now) / 1000)) : s);
        return new Date(dateStyle === "time" ? now : date).toLocaleTimeString(dateLocale, "HH:mm:ss");
    }
}
