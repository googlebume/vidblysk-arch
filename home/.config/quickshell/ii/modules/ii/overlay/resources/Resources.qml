pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.overlay
import qs.kit

StyledOverlayWidget {
    id: root
    minimumWidth: 300
    minimumHeight: 200
    readonly property list<var> resources: [
        {
            "icon": "planner_review",
            "name": Translation.tr("Processor"),
            "history": ResourceUsage.cpuUsageHistory,
            "maxAvailableString": ResourceUsage.maxAvailableCpuString
        },
        {
            "icon": "memory",
            "name": Translation.tr("Memory"),
            "history": ResourceUsage.memoryUsageHistory,
            "maxAvailableString": ResourceUsage.maxAvailableMemoryString
        },
        {
            "icon": "swap_horiz",
            "name": Translation.tr("Swap"),
            "history": ResourceUsage.swapUsageHistory,
            "maxAvailableString": ResourceUsage.maxAvailableSwapString
        },
    ]
    readonly property int tabIndex: Math.max(0, Math.min(resources.length - 1, Persistent.states.overlay.resources.tabIndex))
    readonly property var current: resources[tabIndex]
    readonly property var history: current.history ?? []

    contentItem: OverlayBackground {
        radius: root.contentRadius
        ColumnLayout {
            anchors {
                fill: parent
                margins: 12
            }
            spacing: 12

            SPicker {
                Layout.fillWidth: true
                pickerStyle: "segmented"
                controlSize: "large"
                text: Translation.tr("System load")
                labelsHidden: true
                options: [
                    { tag: 0, icon: "planner_review", text: Translation.tr("Processor") },
                    { tag: 1, icon: "memory", text: Translation.tr("Memory") },
                    { tag: 2, icon: "swap_horiz", text: Translation.tr("Swap") }
                ]
                selection: root.tabIndex
                onPicked: index => {
                    Persistent.states.overlay.resources.tabIndex = index;
                    selection = Qt.binding(() => root.tabIndex);
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12

                Column {
                    Layout.alignment: Qt.AlignTop
                    Layout.minimumWidth: 74 // The graph does not jump when the number gets longer
                    spacing: 2
                    SText {
                        text: root.history.length ? (root.history[root.history.length - 1] * 100).toLocaleString(Translation.locale, "f", 1) + "%" : "--"
                        style: "title"
                        font.features: ({ tnum: 1 })
                    }
                    SText {
                        text: Translation.tr("of %1").arg(root.current.maxAvailableString ?? "--")
                        style: "callout"
                        level: "secondary"
                    }
                }
                ClippingRectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Theme.concentric(root.contentRadius, 12) || Theme.radius.small
                    color: Theme.fill2
                    Graph {
                        anchors.fill: parent
                        values: root.history
                        points: ResourceUsage.historyLength
                        alignment: Graph.Alignment.Right
                        color: Theme.accent
                        onColorChanged: requestPaint()
                    }
                }
            }
        }
    }
}
