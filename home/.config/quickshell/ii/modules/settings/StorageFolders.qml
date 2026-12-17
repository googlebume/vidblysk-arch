pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.kit

/**
 * Folders of the home folder from the largest one. A press goes inside, the path above goes back. Nothing is deleted here.
 */
ColumnLayout {
    id: root
    readonly property var folder: Storage.folders ?? (Storage.progress ? { path: [], size: Storage.progress.counted, rows: Storage.progress.rows, rest: 0 } : null)
    readonly property var path: folder?.path ?? []
    readonly property var rows: [
        ...(folder?.rows ?? []),
        ...(folder?.rest > 0 && Storage.folders ? [{ name: "", size: folder.rest }] : []) // No folder has an empty name
    ]
    function enter(row: var): void {
        if (row.open) Storage.enter([...path, row.name]);
    }
    readonly property string place: path.join("/")
    onPlaceChanged: {
        list.currentIndex = 0;
        list.positionViewAtBeginning();
    }
    Layout.fillWidth: true
    Layout.leftMargin: 8
    Layout.rightMargin: 8
    spacing: 8

    RowLayout {
        spacing: 8
        visible: root.folder !== null
        SPathControl {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            path: [
                { id: "", title: Translation.tr("Home folder"), icon: "home" },
                ...root.path.map((name, i) => ({ id: root.path.slice(0, i + 1).join("/"), title: name, icon: "folder" }))
            ]
            onActivated: index => {
                if (index < root.path.length) Storage.enter(root.path.slice(0, index));
            }
        }
        StyledText {
            text: Storage.size(root.folder?.size ?? 0)
            font.features: ({ tnum: 1 })
            color: Appearance.colors.colSubtext
        }
        SettingsAction {
            visible: Storage.folders !== null
            icon: "open_in_new"
            name: Translation.tr("Show in the file manager")
            onTriggered: Launch.command(["xdg-open", [Storage.home, ...root.path].join("/")], "")
        }
    }
    SettingsNote {
        Layout.leftMargin: 0
        text: Storage.folderError
        color: Appearance.colors.colError
    }
    StorageList {
        id: list
        Layout.fillWidth: true
        Layout.preferredHeight: tall
        property real tall: implicitHeight
        Behavior on tall { enabled: list.visible; SSpring { response: 0.35; epsilon: 0.5 } } // Another folder has more rows or fewer
        visible: count > 0
        tallest: 372 // Half of a row shows that there are more
        rows: root.rows
        idProperty: "name"
        label: Translation.tr("Folders")
        onActivated: row => root.enter(row)
        Keys.onLeftPressed: if (root.path.length > 0) Storage.enter(root.path.slice(0, -1))
        Keys.onRightPressed: if (root.rows[currentIndex]) root.enter(root.rows[currentIndex])
        delegate: SControl {
            id: row
            required property var modelData
            required property int index
            readonly property real share: root.folder?.size > 0 ? modelData.size / root.folder.size : 0
            readonly property string name: modelData.name || Translation.tr("Files and small folders")
            readonly property string amount: modelData.denied ? Translation.tr("No permission to read") : Storage.size(modelData.size)
            width: ListView.view?.width ?? 0
            implicitHeight: content.implicitHeight + 12
            focusable: false
            focusOnPress: false
            liquid: false
            enabled: modelData.open === true
            opacity: 1
            role: Accessible.ListItem
            label: `${name}, ${amount}`
            onPressed: list.pointAt(index)
            onClicked: root.enter(modelData)

            Rectangle {
                anchors.fill: parent
                radius: Theme.radius.small
                color: row.down ? Appearance.colors.colLayer1Active : "transparent"
                SFocusRing { shown: list.ringShown && row.ListView.isCurrentItem; gap: -3 }
            }
            RowLayout {
                id: content
                anchors { left: parent.left; right: parent.right; leftMargin: 8; rightMargin: 4; verticalCenter: parent.verticalCenter }
                spacing: 10
                MaterialSymbol {
                    text: row.modelData.denied ? "folder_off" : row.modelData.name ? "folder" : "draft"
                    iconSize: Appearance.font.pixelSize.larger
                    color: Appearance.colors.colOnSecondaryContainer
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    RowLayout {
                        spacing: 10
                        StyledText {
                            Layout.fillWidth: true
                            elide: Text.ElideMiddle
                            textFormat: Text.PlainText
                            text: row.name
                            color: Appearance.colors.colOnLayer1
                        }
                        StyledText {
                            text: row.modelData.denied ? row.amount : `${row.amount} · ${row.share < 0.01 ? "<1" : Math.round(row.share * 100)}%`
                            font.features: ({ tnum: 1 })
                            color: Appearance.colors.colSubtext
                        }
                    }
                    Rectangle {
                        visible: !row.modelData.denied
                        Layout.fillWidth: true
                        implicitHeight: 4
                        radius: 2
                        color: Theme.track
                        Rectangle {
                            width: Math.max(parent.height, parent.width * Math.min(1, row.share))
                            height: parent.height
                            radius: parent.radius
                            color: Theme.accent
                        }
                    }
                }
                MaterialSymbol {
                    text: "chevron_right"
                    opacity: row.enabled ? 1 : 0
                    iconSize: Appearance.font.pixelSize.larger
                    color: Theme.label2
                }
            }
        }
    }
}
