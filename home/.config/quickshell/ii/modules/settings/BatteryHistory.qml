pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Charge of the battery over a day or a week, see scripts/battery_history.py. Reads only while it is on the screen.
 */
ColumnLayout {
    id: root
    property string title
    required property var duration // seconds => text
    property bool present: false // The laptop has a battery as far as UPower tells
    property var found: null // What the script says about it, also when it can't read the history. null: not known yet
    readonly property bool available: found ?? present
    property string span: "day" // or "week"
    property var report: null
    property bool failed: false
    readonly property var shown: report?.[span] ?? null
    readonly property var rows: {
        const list = [];
        for (const run of shown?.runs ?? []) {
            if (list.length) list.push({ time: new Date(list[list.length - 1].time.getTime() + 1), level: NaN }); // Nothing is known between the runs: a hole in the line
            for (const [time, level, state] of run) list.push({ time: new Date(Math.floor(time) * 1000 + mark), level, state });
        }
        return list;
    }
    readonly property int mark: 7 // ms. SChart formats the axis and the chosen point with one function, this tells a point from a tick
    readonly property var states: { // Of the points, for the callout
        const map = {};
        for (const row of rows) if (row.state !== undefined) map[row.time.getTime()] = row.state;
        return map;
    }

    Layout.fillWidth: true
    spacing: 10

    function timeText(date: var, day: string): string {
        const locale = Qt.locale();
        return [day ? locale.toString(date, day) : "", locale.toString(date, Config.options?.time.format ?? "hh:mm")].filter(text => text).join(", ");
    }
    function label(date: var): string {
        const ms = date.getMilliseconds();
        if (ms === 0) return span === "week" ? Qt.locale().toString(date, "ddd d") : timeText(date, "");
        const state = states[date.getTime()];
        return timeText(date, "ddd d MMM") + (state === 1 ? ` · ${Translation.tr("Charging")}` : "");
    }

    readonly property string summary: {
        if (!shown || shown.low === null) return "";
        const parts = [[shown.battery, Translation.tr("on battery %1")], [shown.plugged, Translation.tr("plugged in %1")], [shown.off, Translation.tr("off or asleep %1")]];
        const spent = parts.filter(part => part[0] >= 60).map(part => part[1].arg(part[0] < 36000 ? root.duration(part[0]) : Translation.tr("%1 h").arg(Math.round(part[0] / 3600)))).join(", ");
        return Translation.tr("Between %1% and %2%").arg(Math.round(shown.low)).arg(Math.round(shown.high)) + (spent ? `: ${spent}` : "");
    }

    Process {
        id: reader
        command: [Quickshell.shellPath("scripts/battery_history.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                let answer = null;
                try { answer = JSON.parse(text); } catch (e) {} // Empty when the script couldn't start
                root.failed = answer?.error ?? true;
                if (answer) root.found = answer.battery;
                if (!root.failed) root.report = answer; // After an error the old picture stays
            }
        }
    }
    Timer {
        interval: 60000
        repeat: true
        triggeredOnStart: true
        running: root.Window.window?.visible === true && root.found !== false
        onTriggered: reader.running = true
    }

    SettingsChoice {
        title: root.title
        currentValue: root.span
        options: [
            { displayName: Translation.tr("24 hours"), value: "day" },
            { displayName: Translation.tr("7 days"), value: "week" }
        ]
        onSelected: newValue => root.span = newValue
    }
    SettingsNote {
        text: root.summary
    }
    SChart {
        id: chart
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        Layout.preferredHeight: 200 * Math.max(1, Theme.textScale)
        label: `${root.title}, ${root.span === "week" ? Translation.tr("7 days") : Translation.tr("24 hours")}. ${root.summary}`
        loading: root.report === null && !root.failed
        emptyText: root.failed ? Translation.tr("Couldn't read the battery history") : Translation.tr("No battery history yet")
        emptyNote: root.failed ? "" : Translation.tr("It appears after the battery charges or discharges a little")
        clipsPlot: false // The points are cut to the range already, and a line at 100% keeps its full width
        xAxis: ({ type: "date", domain: root.shown ? [root.shown.from * 1000, root.shown.to * 1000] : undefined, format: root.label })
        yAxis: ({ domain: [0, 100], values: [0, 25, 50, 75, 100], format: value => `${Math.round(value)}%` })
        SLineMark {
            data: root.rows
            x: "time"
            y: "level"
        }
        readonly property real iconSize: Theme.textSize("callout")
        readonly property var signed: { // Charges of a week come close: an icon that would lie on the one before is left out, its strip stays
            let free = -Infinity;
            return (root.shown?.charging ?? []).map(([from, to]) => {
                const middle = (positionForX(from * 1000) + positionForX(to * 1000)) / 2;
                if (empty || middle - iconSize / 2 < free) return false;
                free = middle + iconSize / 2;
                return true;
            });
        }
        plotBackground: Repeater {
            model: chart.empty ? [] : root.shown.charging
            Item {
                id: band
                required property var modelData
                required property int index
                x: chart.positionForX(modelData[0] * 1000)
                width: Math.max(2, chart.positionForX(modelData[1] * 1000) - x)
                height: parent?.height ?? 0
                Rectangle {
                    anchors.fill: parent
                    color: Qt.alpha(Theme.success, Theme.increaseContrast ? 0.3 : 0.16)
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 3
                    color: Theme.success
                }
                SIcon { // The second sign besides the color
                    x: Math.max(-band.x, Math.min(chart.contentW - band.x - width, (band.width - width) / 2)) // Not over the edge
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 5
                    visible: chart.signed[band.index] ?? false
                    name: "bolt"
                    filled: true
                    size: chart.iconSize
                }
            }
        }
    }
    RowLayout { // Legend
        visible: !chart.empty
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        spacing: 6
        Rectangle {
            Layout.alignment: Qt.AlignTop
            implicitWidth: legendIcon.width + 6
            implicitHeight: legendIcon.height + 2
            radius: Theme.radius.small
            color: Qt.alpha(Theme.success, Theme.increaseContrast ? 0.3 : 0.16)
            SIcon {
                id: legendIcon
                anchors.centerIn: parent
                name: "bolt"
                filled: true
                size: chart.iconSize
            }
        }
        SText {
            Layout.fillWidth: true
            text: Translation.tr("Charging. Where the line breaks, the computer was off or asleep")
            style: "caption"
            level: "secondary"
            wrapMode: Text.WordWrap
        }
    }
    RowLayout {
        visible: root.failed
        Layout.fillWidth: !chart.empty
        Layout.alignment: Qt.AlignHCenter // Alone it stands under the words in the middle
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        spacing: 10
        SettingsNote {
            Layout.leftMargin: 0
            visible: !chart.empty
            text: Translation.tr("Couldn't read the battery history")
        }
        SButton {
            text: Translation.tr("Read again")
            enabled: !reader.running
            onTriggered: reader.running = true
        }
    }
}
