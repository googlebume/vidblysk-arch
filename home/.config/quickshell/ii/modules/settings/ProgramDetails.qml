pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.kit

/**
 * An open row of ProgramList: what is known about the app and what can be done with it
 */
ColumnLayout {
    id: root
    property var app: null
    property var sourceNames: ({})
    property var sizeText: bytes => ""
    readonly property string appId: app?.id ?? ""
    readonly property bool pacman: appId.startsWith("pacman:")
    readonly property bool working: InstalledApps.busyId === appId && appId !== ""
    readonly property string newer: InstalledApps.versions[appId] ?? ""
    readonly property bool hasUpdate: InstalledApps.versions[appId] !== undefined
    readonly property var entry: { // The entries arrive a moment after the first question about them
        const known = DesktopEntries.applications.values;
        return known.length > 0 && app?.entry && !app.gone ? DesktopEntries.byId(app.entry) : null;
    }
    readonly property var notice: InstalledApps.notice?.id === appId ? InstalledApps.notice : null
    readonly property string stays: !app || app.gone ? "" // Why there is no button to delete it
        : app.protected ? Translation.tr("The system or the desktop needs this package, so you cannot delete it")
        : app.runtime ? Translation.tr("Flatpak apps share this runtime. When no app needs it, you can delete it on the “Storage” page.")
        : app.neededBy.length > 0 ? Translation.tr("You cannot delete it while other packages need it") : ""

    property var found: null // Place of a package of pacman: read only for the open one
    readonly property string place: pacman ? found?.place ?? "" : app?.place ?? ""
    readonly property string folder: pacman ? found?.folder ?? "" : app?.source === "appimage" ? place.replace(/\/[^/]*$/, "") : place
    onAppIdChanged: look()
    Component.onCompleted: look()
    function look(): void {
        found = null;
        if (pacman && !app.gone) placeProc.exec([...InstalledApps.script, "where", appId]);
    }
    Process {
        id: placeProc
        stdout: StdioCollector {
            onStreamFinished: {
                const result = InstalledApps.parse(text);
                if (result.id === root.appId || !result.ok) root.found = result;
            }
        }
    }

    function date(seconds: real): string {
        return Translation.locale.toString(new Date(seconds * 1000), `d MMMM yyyy, ${Config.options.time.format}`);
    }
    function short(path: string): string {
        const home = Quickshell.env("HOME");
        return path.startsWith(`${home}/`) ? `~${path.slice(home.length)}` : path;
    }

    component Fact: RowLayout {
        id: fact
        property string label
        property string value
        property bool hasMore: false
        default property alias more: extra.data
        visible: value !== ""
        Layout.fillWidth: true
        spacing: 16
        StyledText {
            Layout.alignment: Qt.AlignTop
            Layout.maximumWidth: root.width * 0.42
            wrapMode: Text.WordWrap
            text: fact.label
            color: Appearance.colors.colOnSecondaryContainer
        }
        StyledText {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            horizontalAlignment: Text.AlignRight
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            text: fact.value
            color: Appearance.colors.colSubtext
        }
        RowLayout {
            id: extra
            visible: fact.hasMore
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: -5 // The button is higher than a line of text
            Layout.bottomMargin: -5
        }
    }
    component Names: ColumnLayout { // Hundreds of packages need glibc
        id: names
        property string label
        property var values: []
        property bool all: false
        readonly property int few: 12
        Layout.fillWidth: true
        spacing: 4
        Connections {
            target: root
            function onAppIdChanged() { names.all = false; }
        }
        Fact {
            label: names.label
            value: names.values.length === 0 ? Translation.tr("None") : (names.all ? names.values : names.values.slice(0, names.few)).join(", ")
        }
        SButton {
            visible: names.values.length > names.few
            Layout.alignment: Qt.AlignRight
            buttonStyle: "borderless"
            controlSize: "small"
            text: names.all ? Translation.tr("Show fewer") : Translation.tr("Show all: %1").arg(names.values.length)
            label: `${names.label}. ${text}`
            onTriggered: names.all = !names.all
        }
    }

    spacing: 8

    StyledText {
        Layout.fillWidth: true
        Layout.leftMargin: 46
        Layout.rightMargin: 8
        visible: text !== ""
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: root.app?.about ?? ""
        color: Appearance.colors.colSubtext
    }
    ColumnLayout {
        Layout.leftMargin: 46 // Under the name
        Layout.rightMargin: 8
        spacing: 6
        visible: !root.app?.gone
        Fact {
            label: Translation.tr("Version")
            value: root.hasUpdate ? root.newer ? Translation.tr("%1, available: %2").arg(root.app?.version ?? "").arg(root.newer) : Translation.tr("%1, a new build is available").arg(root.app?.version ?? "")
                : root.app?.version || Translation.tr("Unknown")
        }
        Fact {
            label: Translation.tr("First installed")
            value: root.app?.first ? root.date(root.app.first) : Translation.tr("Unknown")
        }
        Fact {
            label: Translation.tr("Last updated")
            value: root.app?.updated ? root.date(root.app.updated) : root.app?.changed || root.app?.source === "appimage" ? Translation.tr("Unknown") : Translation.tr("Not updated since then")
        }
        Fact {
            label: Translation.tr("Location")
            value: root.place ? root.app.target ? Translation.tr("%1, a link to %2").arg(root.short(root.place)).arg(root.short(root.app.target)) : root.short(root.place) : root.pacman && root.found === null ? "…" : root.pacman && root.found.ok ? Translation.tr("The package has no files") : Translation.tr("Unknown")
            hasMore: root.folder !== ""
            SettingsAction {
                icon: "folder_open"
                name: Translation.tr("Open the folder")
                onTriggered: Launch.open(root.folder)
            }
        }
        Names {
            visible: root.pacman || root.app?.source === "flatpak" && !root.app.runtime
            label: root.pacman ? Translation.tr("Needs") : Translation.tr("Runtime")
            values: root.app?.depends ?? []
        }
        Names {
            visible: root.pacman || root.app?.runtime === true
            label: root.pacman ? Translation.tr("Needed by packages") : Translation.tr("Needed by apps")
            values: root.app?.neededBy ?? []
        }
    }
    SettingsNote {
        Layout.leftMargin: 46
        text: root.stays
    }
    SettingsNote {
        Layout.leftMargin: 46
        visible: root.app?.source === "repo" && !root.app.gone
        text: Translation.tr("Arch Linux does not support updates of separate packages, so it updates together with the system")
    }
    SettingsNote {
        Layout.leftMargin: 46
        visible: InstalledApps.busyId !== "" && !root.working
        text: Translation.tr("Another action is in progress. Wait until it finishes.")
    }
    SettingsWait {
        Layout.leftMargin: 46
        visible: root.working
        text: InstalledApps.busyCommand === "update" ? Translation.tr("Updating…") : Translation.tr("Deleting…")
    }
    SettingsNote {
        Layout.leftMargin: 46
        visible: root.notice !== null
        text: root.notice?.text ?? ""
        color: root.notice?.error ? Appearance.colors.colError : Appearance.colors.colOnSecondaryContainer
        Accessible.role: Accessible.AlertMessage
        Accessible.name: text
    }
    Flow {
        Layout.fillWidth: true
        Layout.leftMargin: 46
        Layout.rightMargin: 8
        Layout.bottomMargin: 12
        spacing: 6
        visible: !root.app?.gone
        SButton {
            visible: root.entry !== null
            text: Translation.tr("Open")
            onTriggered: Launch.entry(root.entry)
        }
        SButton {
            visible: root.app?.source === "repo"
            text: Translation.tr("Updates of the system")
            onTriggered: SettingsNav.open("about", Translation.tr("Updates"), "")
        }
        SButton {
            visible: root.app?.source === "aur"
            enabled: !InstalledApps.terminalRuns
            text: Translation.tr("Update in the terminal…")
            onTriggered: InstalledApps.updateInTerminal(root.appId)
        }
        SButton {
            visible: ["flatpak", "npm", "uv"].includes(root.app?.source ?? "") && !root.app?.linked
            enabled: !InstalledApps.busy
            text: Translation.tr("Update")
            onTriggered: InstalledApps.update(root.appId)
        }
        SButton {
            id: removeButton
            visible: root.app !== null && root.stays === ""
            enabled: !InstalledApps.busy
            buttonRole: "destructive"
            text: Translation.tr("Delete…")
            onTriggered: InstalledApps.check(root.appId, "keep")
        }
    }

    Connections {
        target: InstalledApps
        function onChecked(id, way, result, changed) {
            if (id !== root.appId) return;
            const open = question.item?.isPresented ?? false;
            if (result.error && !open) return InstalledApps.report(id, root.app.title, result.error, true);
            // After a change the list of the other way is old as well
            question.lists = Object.assign({}, open && !changed ? question.lists : {}, { [way]: result });
            if (open) return; // It shows the answer when its way is chosen
            question.way = way;
            question.changed = changed;
            if (question.item) question.item.present(); // It was closing
            else question.active = true;
        }
    }
    Loader {
        id: question
        property var lists: ({})
        property string way: "keep"
        property bool changed: false
        active: false
        visible: false // It moves to the window
        sourceComponent: ProgramRemoval {
            source: removeButton
            app: root.app
            lists: question.lists
            way: question.way
            changed: question.changed
            sizeText: root.sizeText
            onAsked: way => InstalledApps.check(root.appId, way)
            onDismissed: InstalledApps.stopCheck()
            onConfirmed: (way, names) => InstalledApps.remove(root.appId, way, names)
            Component.onCompleted: present()
            onClosed: if (!isPresented) question.active = false
        }
    }
}
