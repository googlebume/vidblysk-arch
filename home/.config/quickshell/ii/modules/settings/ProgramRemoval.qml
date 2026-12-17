pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.common
import qs.kit

/**
 * The question before an app is deleted, with every package that goes together with it. When other packages need its
 * dependencies too, there are two ways: they stay, or they go with everything that needs them.
 */
SAlert {
    id: root
    property var app: null
    property var lists: ({}) // Way -> result of the script, or { error }. A way is asked for when it is chosen
    property string way: "keep" // or "all"
    property bool changed: false
    property var sizeText: bytes => ""
    readonly property var current: lists[way]?.items ? lists[way] : null // Only the list of the chosen way counts, never the other one
    readonly property var items: current?.items ?? []
    readonly property bool choice: Object.values(lists).some(list => list.shared > 0)
    readonly property var apps: items.filter((item, index) => index === 0 || item.app) // The chosen one is the first
    readonly property string total: sizeText(items.reduce((sum, item) => sum + (item.size ?? 0), 0))
    signal asked(string way)
    signal confirmed(string way, var names)

    function short(names: var): string {
        const few = names.slice(0, 3).map(name => root.titles[name] ?? name).join(", ");
        return names.length > 3 ? Translation.tr("%1 and others: %2").arg(few).arg(names.length - 3) : few;
    }
    readonly property var titles: { // Of packages of pacman
        const found = {};
        for (const item of InstalledApps.items) if (item.id.startsWith("pacman:")) found[item.name] = item.title;
        return found;
    }
    readonly property var going: { // What the list shows
        const row = item => ({ name: way === "all" && item.app ? root.titles[item.name] ?? item.name : item.name, size: item.size,
            note: item.optional.length > 0 ? Translation.tr("Optional for: %1").arg(short(item.optional)) : "" });
        if (way !== "all" || apps.length < 2) return items.map(row);
        const others = items.filter((item, index) => index > 0 && !item.app);
        return [{ heading: Translation.tr("Apps: %1").arg(apps.length) }, ...apps.map(row),
            ...(others.length > 0 ? [{ heading: Translation.tr("Libraries and other packages: %1").arg(others.length) }, ...others.map(row)] : [])];
    }
    readonly property var staying: (current?.kept ?? []).map(item => ({ name: item.name,
        note: item.neededBy.length > 0 ? Translation.tr("Needed by: %1").arg(short(item.neededBy)) : Translation.tr("Installed separately") }))

    showsIcon: false
    cardWidth: 412 // Both buttons in one row, also with the number of apps
    title: Translation.tr("Delete “%1”?").arg(app?.title ?? "")
    message: [
        changed ? Translation.tr("The list is different now. Look at it again.") : "",
        !current ? ""
            : apps.length > 1 ? Translation.tr("Apps to delete: %1, packages in all: %2, together %3.").arg(apps.length).arg(items.length).arg(total)
            : items.length > 1 ? Translation.tr("Packages to delete: %1, together %2.").arg(items.length).arg(total) : Translation.tr("Size: %1.").arg(total),
        way === "all" ? Translation.tr("What the system and the desktop need always stays.") : "",
        app?.source === "appimage" ? (app.target ? Translation.tr("The link %1 goes to the trash, the file %2 stays.").arg(app.place).arg(app.target) : Translation.tr("The file %1 goes to the trash. You can restore it from there.").arg(app.place))
            : app?.source === "flatpak" ? Translation.tr("The data of the app stays in %1. You can install the app again.").arg(`~/.var/app/${app.name}`)
            : app?.source === "npm" || app?.source === "uv" ? (app.local ? "" : Translation.tr("You can install it again."))
            : items.length > 0 && items.every(item => !item.local) ? Translation.tr("Your settings in the home folder stay. You can install the app again.") // Nobody knows that about an own package
            : Translation.tr("Your settings in the home folder stay.")
    ].filter(part => part).join(" ")
    accessory: choice || items.length > 1 || items.some(item => item.optional.length > 0) ? content : null
    actions: [
        { text: Translation.tr("Cancel"), role: "cancel" },
        { text: way === "all" && apps.length > 1 ? Translation.tr("Delete apps: %1").arg(apps.length) : Translation.tr("Delete"), role: "destructive", enabled: current !== null,
            action: () => { if (root.current) root.confirmed(root.way, root.current.items.map(item => item.name)); } }
    ]

    component Packages: Rectangle {
        id: box
        property var rows: []
        property real most: 168
        property string label
        width: parent.width
        height: Math.min(list.contentHeight + 16, most)
        radius: Theme.radius.control
        color: Theme.fill2
        border.width: list.activeFocus ? 2 : 0
        border.color: Theme.focusRing
        ListView { // A cascade can hold hundreds of packages
            id: list
            anchors.fill: parent
            anchors.margins: 8
            clip: true
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            activeFocusOnTab: contentHeight > height
            keyNavigationEnabled: false
            Keys.onUpPressed: contentY = Math.max(originY, contentY - 40)
            Keys.onDownPressed: contentY = Math.min(Math.max(originY, originY + contentHeight - height), contentY + 40)
            Accessible.role: Accessible.List
            Accessible.name: `${box.label} ${box.rows.map(row => row.heading ?? row.name).join(", ")}`
            model: box.rows
            delegate: Item {
                id: line
                required property var modelData
                required property int index
                readonly property bool heading: modelData.heading !== undefined
                width: list.width - 10 // The scroll bar
                height: name.height + (note.visible ? note.height : 0) + (heading && index > 0 ? 6 : 0)
                SText {
                    id: name
                    y: line.heading && line.index > 0 ? 6 : 0
                    width: parent.width - (size.text ? size.width + 12 : 0)
                    wrapMode: Text.Wrap
                    text: line.modelData.heading ?? line.modelData.name
                    style: line.heading ? "subheadline" : "callout"
                    emphasized: line.heading
                }
                SText {
                    id: size
                    anchors.right: parent.right
                    text: line.modelData.size === undefined ? "" : root.sizeText(line.modelData.size)
                    style: "callout"
                    level: "secondary"
                }
                SText {
                    id: note
                    visible: text !== ""
                    anchors.top: name.bottom
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: line.modelData.note ?? ""
                    style: "subheadline"
                    level: "secondary"
                }
            }
        }
        SScrollBar {
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
            flickable: list
            Component.onCompleted: flash()
        }
    }
    Component {
        id: content
        Column {
            id: column
            // The buttons stay on the screen in a small window too
            readonly property real room: Math.max(72, Math.min(230, root.height - (root.choice ? 275 : 200) * Math.max(1, Theme.textScale)))
            readonly property bool tight: room < 200 // Only one of the two lists at a time
            spacing: 8
            topPadding: 4
            SPicker {
                visible: root.choice
                width: parent.width
                pickerStyle: "radioGroup"
                labelsHidden: true
                text: Translation.tr("Shared dependencies")
                options: [{ text: Translation.tr("Keep shared dependencies"), tag: "keep" }, { text: Translation.tr("Delete completely"), tag: "all" }]
                selection: root.way
                onPicked: tag => {
                    root.way = tag;
                    root.changed = false;
                    if (!root.lists[tag]) root.asked(tag);
                }
            }
            Row {
                visible: !root.lists[root.way]
                spacing: 8
                SSpinner { size: 14; anchors.verticalCenter: parent.verticalCenter }
                SText { text: Translation.tr("Working out the list…"); style: "callout"; level: "secondary" }
            }
            SText {
                visible: text !== ""
                width: parent.width
                wrapMode: Text.Wrap
                text: root.lists[root.way]?.error ?? ""
                style: "callout"
                color: Theme.red
            }
            Packages {
                visible: (root.going.length > 1 || root.items.some(item => item.optional.length > 0)) && !(column.tight && stays.visible && stays.isExpanded)
                label: Translation.tr("What goes")
                rows: root.going
                most: stays.visible && stays.isExpanded ? column.room / 2 : column.room - (stays.visible ? 30 : 0)
            }
            SDisclosureGroup {
                id: stays
                visible: root.way === "keep" && root.staying.length > 0
                label: Translation.tr("Dependencies that stay: %1").arg(root.staying.length)
                Packages {
                    label: stays.label
                    rows: root.staying
                    most: column.tight ? column.room - 30 : column.room / 2
                }
            }
        }
    }
}
