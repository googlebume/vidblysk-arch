pragma ComponentBehavior: Bound
import qs.services
import qs.kit
import qs.modules.common
import qs.modules.common.functions
import QtQuick

/** Processor, memory and swap. In the medium size also a chart of what ResourceUsage remembers, in the large one amounts as well. */
WidgetContent {
    id: root
    readonly property var metrics: ({
        cpu: { name: Translation.tr("Processor"), value: ResourceUsage.cpuUsage, icon: "memory", ready: true, tone: Theme.blue, history: ResourceUsage.cpuUsageHistory },
        memory: { name: Translation.tr("Memory"), value: ResourceUsage.memoryUsedPercentage, icon: "memory_alt", ready: true, tone: Theme.green, history: ResourceUsage.memoryUsageHistory, amount: amount(ResourceUsage.memoryUsed, ResourceUsage.memoryTotal) },
        swap: { name: Translation.tr("Swap"), value: ResourceUsage.swapUsedPercentage, icon: "swap_horiz", ready: true, tone: Theme.orange, history: ResourceUsage.swapUsageHistory, amount: amount(ResourceUsage.swapUsed, ResourceUsage.swapTotal) }
    })
    readonly property var shown: ["cpu", "memory", "swap"].filter(key => options[key] && (key !== "swap" || ResourceUsage.swapTotal > 1))
    readonly property var drawn: ["swap", "memory", "cpu"].filter(key => options.graph.includes(key) && (key !== "swap" || ResourceUsage.swapTotal > 1)) // The last one lies on top
    readonly property bool wide: size === "medium" && shown.length > 0 && drawn.length > 0
    readonly property bool large: size === "large"
    readonly property bool rows: ["bar", "cells"].includes(options.shape) // With names. The others have symbols
    function toneOf(key: string): color { return options.color === "accent" ? Theme.accent : options.color === "mono" ? Theme.label : metrics[key].tone; }
    function percent(value: real): int { return Math.round(value * 100); }
    function amount(used: real, total: real): string { return Translation.tr("%1 of %2").arg((used / 1048576).toFixed(1)).arg(ResourceUsage.kbToGbString(total)); }

    summary: shown.map(key => `${metrics[key].name} ${percent(metrics[key].value)} %`).join(", ")
    clickable: true
    fluid: options.shape === "column"
    onClicked: Launch.shell(Config.options.apps.taskManager)

    SText {
        visible: root.shown.length === 0 && (root.size === "small" || root.drawn.length === 0)
        anchors.centerIn: parent
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: Translation.tr("Nothing is chosen to show")
        color: root.secondary
    }
    Column {
        id: gauges
        width: root.wide ? Math.round((root.width - root.margin) * 0.42) : root.width
        y: root.large ? 0 : (root.height - height) / 2
        spacing: Math.round(12 * Theme.textScale)
        Repeater {
            model: root.rows ? root.shown : []
            Column {
                id: line
                required property string modelData
                readonly property var metric: root.metrics[modelData]
                readonly property int part: root.percent(metric.value)
                width: parent.width
                spacing: Math.round(3 * Theme.textScale)
                Item {
                    width: parent.width
                    height: name.height
                    SText { id: name; width: Math.min(implicitWidth, parent.width - number.width - 4); text: line.metric.name; elide: Text.ElideRight; color: root.large ? Theme.label : root.secondary }
                    SText {
                        visible: root.large
                        anchors { left: name.right; leftMargin: 8; right: number.left; rightMargin: 8; baseline: name.baseline }
                        text: line.metric.amount ?? ""
                        font { pixelSize: root.smallText; features: ({ tnum: 1 }) }
                        elide: Text.ElideRight
                        color: root.secondary
                    }
                    SText { id: number; anchors.right: parent.right; text: `${line.part} %`; emphasized: true; font.features: ({ tnum: 1 }) }
                }
                WidgetIndicator {
                    width: parent.width
                    shape: root.options.shape
                    value: line.metric.value
                    glass: root.options.glass
                    widget: root
                    tint: root.toneOf(line.modelData)
                    ramp: root.options.color === "ramp"
                    label: line.metric.name
                }
            }
        }
    }
    Loader {
        id: others
        active: !root.rows && root.shown.length > 0
        width: gauges.width
        height: root.large && root.drawn.length > 0 ? Math.round(root.height * 0.4) : root.height
        sourceComponent: WidgetLevels {
            widget: root
            wanted: root.shown
            sources: root.metrics
            shape: root.options.shape
            glass: root.options.glass
            color: root.options.color
        }
    }
    Loader {
        active: root.size !== "small" && root.drawn.length > 0
        anchors {
            left: root.wide ? gauges.right : parent.left
            leftMargin: root.wide ? root.margin : 0
            right: parent.right
            top: root.large && root.shown.length ? (root.rows ? gauges.bottom : others.bottom) : parent.top
            topMargin: root.large && root.shown.length ? root.margin : 0
            bottom: parent.bottom
        }
        sourceComponent: Item {
            id: graph
            readonly property var lines: root.drawn.map(key => root.metrics[key])
            readonly property real footer: minutes.height + 4
            Rectangle {
                anchors { fill: parent; bottomMargin: graph.footer }
                radius: Theme.radius.small
                color: Theme.fill2
                clip: true
                WidgetChart {
                    anchors { fill: parent; topMargin: 2 }
                    style: root.options.chart
                    series: root.drawn.map(key => ({ name: root.metrics[key].name, color: root.metrics[key].tone, values: root.metrics[key].history }))
                    length: ResourceUsage.historyLength
                }
            }
            SText { id: minutes; anchors.bottom: parent.bottom; text: Translation.tr("%1 min ago").arg(Math.max(1, Math.round(ResourceUsage.historyLength * Config.options.resources.updateInterval / 60000))); font.pixelSize: root.smallText; color: root.secondary }
            SText { // Which line is which, without looking at the colors on the left
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                visible: root.large || root.drawn.some(key => !root.shown.includes(key))
                text: graph.lines.map(line => line.name).join(" · ")
                font.pixelSize: root.smallText
                color: root.secondary
            }
            SText { anchors { bottom: parent.bottom; right: parent.right } text: Translation.tr("Now"); font.pixelSize: root.smallText; color: root.secondary }
        }
    }
}
