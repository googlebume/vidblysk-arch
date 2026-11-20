import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

StyledPopup {
    id: root

    readonly property real columnWidth: 160
    component ResourceRow: StyledPopupValueRow {
        width: Math.max(root.columnWidth, implicitWidth) // Values line up on the right
    }

    // Helper function to format KB to GB
    function formatKB(kb) {
        return ResourceUsage.kbToGbString(kb);
    }

    Row {
        anchors.centerIn: parent
        spacing: 20

        Column {
            anchors.top: parent.top
            spacing: 8

            StyledPopupHeaderRow {
                icon: "memory"
                label: Translation.tr("Memory")
            }
            Graph {
                width: root.columnWidth
                height: 40
                points: ResourceUsage.historyLength
                alignment: Graph.Alignment.Right
                values: ResourceUsage.memoryUsageHistory
                fillOpacity: 0.25
            }
            Column {
                spacing: 4
                ResourceRow {
                    icon: "clock_loader_60"
                    label: Translation.tr("Used:")
                    value: root.formatKB(ResourceUsage.memoryUsed)
                }
                ResourceRow {
                    icon: "check_circle"
                    label: Translation.tr("Free:")
                    value: root.formatKB(ResourceUsage.memoryFree)
                }
                ResourceRow {
                    icon: "empty_dashboard"
                    label: Translation.tr("Total:")
                    value: root.formatKB(ResourceUsage.memoryTotal)
                }
            }
        }

        Column {
            visible: ResourceUsage.swapTotal > 0
            anchors.top: parent.top
            spacing: 8

            StyledPopupHeaderRow {
                icon: "swap_horiz"
                label: Translation.tr("Swap")
            }
            Graph {
                width: root.columnWidth
                height: 40
                points: ResourceUsage.historyLength
                alignment: Graph.Alignment.Right
                values: ResourceUsage.swapUsageHistory
                fillOpacity: 0.25
            }
            Column {
                spacing: 4
                ResourceRow {
                    icon: "clock_loader_60"
                    label: Translation.tr("Used:")
                    value: root.formatKB(ResourceUsage.swapUsed)
                }
                ResourceRow {
                    icon: "check_circle"
                    label: Translation.tr("Free:")
                    value: root.formatKB(ResourceUsage.swapFree)
                }
                ResourceRow {
                    icon: "empty_dashboard"
                    label: Translation.tr("Total:")
                    value: root.formatKB(ResourceUsage.swapTotal)
                }
            }
        }

        Column {
            anchors.top: parent.top
            spacing: 8

            StyledPopupHeaderRow {
                icon: "planner_review"
                label: Translation.tr("Processor")
            }
            Graph {
                width: root.columnWidth
                height: 40
                points: ResourceUsage.historyLength
                alignment: Graph.Alignment.Right
                values: ResourceUsage.cpuUsageHistory
                fillOpacity: 0.25
            }
            Column {
                spacing: 4
                ResourceRow {
                    icon: "bolt"
                    label: Translation.tr("Load:")
                    value: `${Math.round(ResourceUsage.cpuUsage * 100)}%`
                }
            }
        }
    }
}
