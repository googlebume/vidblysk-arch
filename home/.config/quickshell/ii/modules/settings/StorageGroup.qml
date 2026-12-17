pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

/**
 * Items of one kind that need a look before they go: closed at first, with their number and size.
 * The checkbox before the title takes all of them, also the ones a closed group does not show.
 */
Item {
    id: root
    property string title
    property string note
    property var items: []
    property var chosen: ({}) // id → true
    readonly property var available: items.filter(item => !item.blocked)
    readonly property var picked: available.filter(item => chosen[item.id])
    readonly property bool least: items.some(item => item.least)
    readonly property string total: Storage.size(items.reduce((sum, item) => sum + item.size, 0))
    signal edited(var items, bool chosen) // All at once: one new state of the page, not one for each row

    Layout.fillWidth: true
    Layout.leftMargin: 8
    Layout.rightMargin: 8
    implicitHeight: group.height
    visible: items.length > 0

    SToggle { // Under the checkboxes of the rows without a group
        id: all
        y: (group.header.height - height) / 2
        labelsHidden: true
        text: Translation.tr("Select all: %1").arg(root.title)
        enabled: root.available.length > 0 && !Storage.busy
        isOn: root.available.length > 0 && root.picked.length === root.available.length
        mixed: root.picked.length > 0 && root.picked.length < root.available.length
        onToggled: {
            const on = root.picked.length < root.available.length;
            isOn = Qt.binding(() => root.available.length > 0 && root.picked.length === root.available.length);
            mixed = Qt.binding(() => root.picked.length > 0 && root.picked.length < root.available.length);
            root.edited(root.available, on);
        }
    }
    SDisclosureGroup {
        id: group
        x: all.width + 10
        width: parent.width - x
        indent: 0
        label: `${root.title}: ${root.items.length}, ${root.total}`
        labelView: RowLayout {
            x: 22
            width: (parent?.width ?? 22) - 22
            spacing: 10
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: `${root.title}:\u00a0${root.items.length}`
                color: Appearance.colors.colOnLayer1
            }
            StyledText {
                text: root.picked.length > 0 ? Translation.tr("Selected: %1").arg(root.picked.length) : root.least ? Translation.tr("%1 or more").arg(root.total) : root.total
                font.features: ({ tnum: 1 })
                color: root.picked.length > 0 ? Theme.accent : Appearance.colors.colSubtext
            }
        }

        Loader {
            width: parent.width
            active: group.isExpanded || visible // A closed group has no rows. While it closes they are still seen
            sourceComponent: Column {
                spacing: 4
                SettingsNote {
                    x: 8
                    width: parent.width - 16
                    text: root.note
                }
                StorageList {
                    id: list
                    width: parent.width
                    rows: root.items
                    label: root.title
                    onActivated: item => {
                        if (!item.blocked && !Storage.busy) root.edited([item], !root.chosen[item.id]);
                    }
                    delegate: StorageRow {
                        id: row
                        required property var modelData
                        required property int index
                        width: ListView.view?.width ?? 0
                        item: modelData
                        endMargin: 3 // In line with the size of the group
                        focusable: false
                        focusOnPress: false
                        ringShown: list.ringShown && ListView.isCurrentItem
                        chosen: root.chosen[modelData.id] === true
                        onPressed: list.pointAt(index)
                        onPicked: chosen => root.edited([modelData], chosen)
                        button: modelData.kind === "orphan" && blocked === "" ? keepButton : null
                        Component {
                            id: keepButton
                            SButton {
                                controlSize: "small"
                                text: Translation.tr("Keep")
                                label: `${text}: ${row.modelData.name}`
                                enabled: !Storage.busy
                                working: Storage.busyCommand === "keep" && Storage.titles[row.modelData.id] !== undefined
                                onTriggered: Storage.keep(row.modelData)
                                SHelpTag { text: Translation.tr("The package is not in this list any more") }
                            }
                        }
                    }
                }
            }
        }
    }
}
