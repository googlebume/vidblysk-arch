pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.kit

/**
 * Which sources to update, with the number of updates in each. The system is not one of them
 */
SAlert {
    id: root
    property var names: ({}) // Group -> name
    property var skipped: []
    readonly property var counts: InstalledApps.newer
    readonly property var chosen: InstalledApps.groups.filter(group => counts[group].length > 0 && !skipped.includes(group))
    signal confirmed(var chosen)

    showsIcon: false
    cardWidth: 340
    title: Translation.tr("Update apps")
    message: [
        chosen.includes("aur") ? Translation.tr("AUR opens in the terminal, so that you can read what it builds.") : "",
        chosen.some(group => group !== "aur") ? Translation.tr("The updates go on also when you close this window.") : ""
    ].filter(part => part).join(" ")
    accessory: Component {
        Column {
            spacing: 8
            topPadding: 6
            Repeater {
                model: InstalledApps.groups
                SToggle {
                    required property string modelData
                    readonly property int count: root.counts[modelData].length
                    width: parent.width
                    enabled: count > 0
                    isOn: root.chosen.includes(modelData)
                    text: `${root.names[modelData]}: ${count}`
                    onToggled: isOn => root.skipped = isOn ? root.skipped.filter(group => group !== modelData) : [...root.skipped, modelData]
                }
            }
        }
    }
    actions: [
        { text: Translation.tr("Cancel"), role: "cancel" },
        { text: Translation.tr("Update: %1").arg(chosen.reduce((sum, group) => sum + counts[group].length, 0)), enabled: chosen.length > 0, action: () => root.confirmed(root.chosen) }
    ]
}
