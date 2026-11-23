pragma Singleton
pragma ComponentBehavior: Bound
import qs
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * A nice wrapper for date and time strings.
 */
Singleton {
    property var clock: SystemClock {
        id: clock
        precision: {
            if (Config.options.time.secondPrecision || GlobalStates.screenLocked)
                return SystemClock.Seconds;
            return SystemClock.Minutes;
        }
    }
    property string time: Translation.locale.toString(clock.date, Config.options?.time.format ?? "hh:mm")
    property string shortDate: Translation.locale.toString(clock.date, Config.options?.time.shortDateFormat ?? "dd/MM")
    property string date: Translation.locale.toString(clock.date, Config.options?.time.dateWithYearFormat ?? "dd/MM/yyyy")
    property string longDate: Translation.locale.toString(clock.date, Config.options?.time.dateFormat ?? "dddd, dd/MM")
    property string collapsedCalendarFormat: Translation.locale.toString(clock.date, Translation.tr("dddd, MMMM d"))
    property string uptime: ""

    Timer {
        interval: 10
        running: true
        repeat: true
        onTriggered: {
            fileUptime.reload();
            const textUptime = fileUptime.text();
            const uptimeSeconds = Number(textUptime.split(" ")[0] ?? 0);

            // Convert seconds to days, hours, and minutes
            const days = Math.floor(uptimeSeconds / 86400);
            const hours = Math.floor((uptimeSeconds % 86400) / 3600);
            const minutes = Math.floor((uptimeSeconds % 3600) / 60);

            // Build the formatted uptime string
            let formatted = "";
            if (days > 0)
                formatted += Translation.tr("%1 d").arg(days);
            if (hours > 0)
                formatted += (formatted ? " " : "") + Translation.tr("%1 h").arg(hours);
            if (minutes > 0 || !formatted)
                formatted += (formatted ? " " : "") + Translation.tr("%1 min").arg(minutes);
            uptime = formatted;
            interval = Config.options?.resources?.updateInterval ?? 3000;
        }
    }

    FileView {
        id: fileUptime

        path: "/proc/uptime"
    }
}
