pragma ComponentBehavior: Bound
import qs.kit
import QtQuick

/** The last readings as SChart: the newest one at the right edge, from 0 to 1. `style`: line (the last series also has an area), area, bars. */
Item {
    id: root
    property string style: "line"
    property var series: [] // [{ name, color, values }]
    property int length: 60 // How many readings fill the width
    readonly property var rows: series.reduce((all, s) => all.concat(Array.from(s.values).slice(-length).map((v, i, list) => ({ name: s.name, at: length - list.length + i, value: Math.max(0, Math.min(1, v)) }))), [])
    readonly property int buckets: Math.max(1, Math.round(12 / Math.max(1, series.length) + 4))
    readonly property var bars: { // Averages: 60 thin bars would only be noise
        const all = [];
        for (const s of series) {
            const values = Array.from(s.values).slice(-length), size = length / buckets;
            for (let b = 0; b < buckets; b++) {
                const part = values.filter((_, i) => Math.floor((length - values.length + i) / size) === b);
                all.push({ name: s.name, at: String(b), value: part.length ? part.reduce((sum, v) => sum + v, 0) / part.length : 0 });
            }
        }
        return all;
    }
    readonly property var colors: series.reduce((all, s) => Object.assign(all, { [s.name]: s.color }), {})
    component Plot: SChart {
        anchors.fill: parent
        enabled: false // Nothing to select, and a press belongs to the widget
        opacity: 1
        legend: "hidden"
        selectionMode: "none"
        callout: false
        animateChanges: false
        emptyText: ""
        foregroundStyleScale: root.colors
        yAxis: ({ hidden: true, domain: [0, 1], grid: false })
        Accessible.ignored: true
    }
    Loader { anchors.fill: parent; sourceComponent: root.style === "bars" ? columns : lines }
    Component {
        id: lines
        Plot {
            xAxis: ({ hidden: true, type: "linear", domain: [0, root.length - 1], grid: false })
            SAreaMark { data: root.style === "area" ? root.rows : root.rows.filter(row => row.name === root.series[root.series.length - 1]?.name); x: "at"; y: "value"; foregroundStyleBy: "name"; stacking: "unstacked"; markOpacity: 0.3 }
            SLineMark { data: root.rows; x: "at"; y: "value"; foregroundStyleBy: "name"; lineWidth: 2 }
        }
    }
    Component {
        id: columns
        Plot {
            xAxis: ({ hidden: true, grid: false })
            SBarMark { data: root.bars; x: "at"; y: "value"; foregroundStyleBy: "name"; stacking: "grouped"; cornerRadius: 3 }
        }
    }
}
