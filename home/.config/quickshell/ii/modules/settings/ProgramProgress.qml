import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

/**
 * One source of an update of many apps: it waits, goes on, or is over with a result of its own
 */
RowLayout {
    id: root
    property var entry: ({})
    property string name
    readonly property bool terminal: entry.group === "aur"
    readonly property bool failed: entry.state === "done" && !entry.ok
    readonly property string result: entry.state === "waiting" ? Translation.tr("Waiting: %1").arg(entry.total)
        : entry.state === "running" ? terminal ? Translation.tr("Goes on in the terminal") : Translation.tr("Updating: %1").arg(entry.total)
        : entry.ok ? terminal ? Translation.tr("The update in the terminal is over") : entry.updated > 0 ? Translation.tr("Updated: %1").arg(entry.updated) : Translation.tr("There is no newer version")
        : [entry.updated > 0 ? Translation.tr("Updated: %1 of %2").arg(entry.updated).arg(entry.total) : "",
            entry.error ? InstalledApps.say(entry.error) : Translation.tr("The update in the terminal did not finish")].filter(part => part).join(". ")
    Layout.fillWidth: true
    spacing: 8
    Accessible.role: Accessible.StaticText
    Accessible.name: `${name}: ${result}`

    Item {
        Layout.alignment: Qt.AlignTop
        implicitWidth: 16
        implicitHeight: 16
        SSpinner {
            anchors.centerIn: parent
            size: 14
            visible: root.entry.state === "running"
        }
        MaterialSymbol {
            anchors.centerIn: parent
            visible: root.entry.state !== "running"
            text: root.failed ? "error" : root.entry.state === "done" ? "check" : "schedule"
            iconSize: 16
            color: root.failed ? Appearance.colors.colError : Appearance.colors.colSubtext
        }
    }
    SettingsNote {
        Layout.leftMargin: 0
        textFormat: Text.PlainText
        text: `${root.name}: ${root.result}`
        color: root.failed ? Appearance.colors.colError : Appearance.colors.colOnSecondaryContainer
    }
}
