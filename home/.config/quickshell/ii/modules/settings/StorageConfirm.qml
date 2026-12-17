pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

/**
 * What exactly goes, how much it takes and if it can come back. No button is the default one: Return deletes nothing.
 */
SAlert {
    id: root
    property var items: []
    property var packages: [] // All that go with the chosen orphans
    readonly property bool safe: items.every(item => item.group === "safe")
    readonly property bool least: items.some(item => item.least)
    readonly property bool volumes: items.some(item => item.kind === "volume")
    readonly property string total: Storage.size(items.reduce((sum, item) => sum + item.size, 0))
    readonly property var lines: [ // Volumes come first, each with its warning: among hundreds of images nobody would see them
        ...items.filter(item => item.kind === "volume").map(item => ({ name: Storage.nameOf(item), note: item.note ? Storage.say(item.note) : "", size: Storage.sizeOf(item), key: item.id })),
        ...items.filter(item => !["orphan", "volume"].includes(item.kind)).map(item => ({ name: (item.names ?? []).join("\n") || Storage.nameOf(item), size: Storage.sizeOf(item), key: item.id })),
        ...packages.map(name => {
            const known = items.find(item => item.kind === "orphan" && item.name === name);
            return { name: known ? name : Translation.tr("%1 (goes with them)").arg(name), size: known ? Storage.sizeOf(known) : "", key: "package:" + name };
        })
    ]
    signal confirmed()

    showsIcon: false
    cardWidth: 400
    title: safe ? Translation.tr("Clean the selected items?") : Translation.tr("Delete the selected items?")
    message: [
        Translation.tr("Total size: %1.").arg(least ? Translation.tr("%1 or more").arg(total) : total),
        !safe ? Translation.tr("You cannot restore them.") : items.some(item => !item.lasting) ? Translation.tr("The system and the apps create caches again when they need them.") : "",
        items.some(item => item.lasting) ? Translation.tr("Old crash reports and journal records are deleted for good.") : "",
        ...new Set(items.filter(item => item.kind === "cache" && item.note).map(item => Storage.say(item.note) + ".")),
        volumes ? Translation.tr("A Docker volume can contain a database. Make sure that you do not need its data.") : "",
        packages.length > 0 ? Translation.tr("You can install the packages again. Your settings of these packages stay.") : "",
        items.some(item => item.root) ? Translation.tr("The system asks for your password.") : ""
    ].filter(text => text).join(" ")
    accessory: Item {
        implicitHeight: list.height + 14
        Rectangle {
            y: 4
            width: parent.width
            height: list.height + 8
            radius: Theme.radius.control
            color: Theme.fill2
            StorageList {
                id: list
                x: 4
                y: 4
                width: parent.width - 8
                tallest: 158 // Half of a row shows that there are more
                rows: root.lines
                idProperty: "key"
                label: Translation.tr("Selected items")
                activeFocusOnTab: interactive // Only to scroll it
                delegate: Item {
                    id: line
                    required property var modelData
                    width: ListView.view?.width ?? 0
                    implicitHeight: name.implicitHeight + (about.visible ? about.implicitHeight : 0) + 4
                    Accessible.role: Accessible.ListItem
                    Accessible.name: [modelData.name, modelData.note, modelData.size].filter(text => text).join(", ")
                    Rectangle {
                        anchors.fill: parent
                        visible: list.ringShown && line.ListView.isCurrentItem
                        radius: Theme.radius.small
                        color: Theme.fill
                    }
                    SText {
                        id: name
                        x: 6
                        y: 2
                        width: parent.width - amount.width - 24
                        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                        style: "callout"
                        text: line.modelData.name
                    }
                    SText {
                        id: about
                        visible: text !== ""
                        x: 6
                        y: 2 + name.implicitHeight
                        width: name.width
                        wrapMode: Text.WordWrap
                        style: "caption"
                        level: "secondary"
                        text: line.modelData.note ?? ""
                    }
                    SText {
                        id: amount
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        y: 2
                        style: "callout"
                        level: "secondary"
                        text: line.modelData.size
                    }
                }
            }
        }
    }
    actions: [
        { text: Translation.tr("Cancel"), role: "cancel" },
        { text: safe ? Translation.tr("Clean") : Translation.tr("Delete"), role: "destructive", action: () => root.confirmed() }
    ]
}
