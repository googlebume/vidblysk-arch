pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

ContentPage {
    id: page
    forceWidth: true
    Component.onCompleted: Storage.open()

    // Safe items are chosen until the user says no, the others never are on their own
    property var refused: ({})
    property var chosen: ({})
    readonly property var safeItems: Storage.items.filter(item => item.group === "safe")
    readonly property var safeChosen: safeItems.filter(item => !item.blocked && !refused[item.id])
    readonly property var otherChosen: Storage.items.filter(item => item.group === "check" && !item.blocked && chosen[item.id])
    function kind(name: string): var {
        return Storage.items.filter(item => item.kind === name);
    }
    function total(items: var): string {
        const size = Storage.size(items.reduce((sum, item) => sum + item.size, 0));
        return items.some(item => item.least) ? Translation.tr("%1 or more").arg(size) : size;
    }
    function choose(items: var, on: bool): void {
        const next = Object.assign({}, page.chosen);
        for (const item of items) if (on) next[item.id] = true; else delete next[item.id];
        page.chosen = next;
    }
    function forget(): void { // What is gone or may not go now does not come back as chosen
        const here = {};
        for (const item of Storage.items) if (!item.blocked) here[item.id] = true;
        const kept = Object.keys(page.chosen).filter(id => here[id]);
        if (kept.length < Object.keys(page.chosen).length) page.chosen = Object.assign({}, ...kept.map(id => ({ [id]: true })));
    }
    function ask(items: var, packages: var, source: Item): void {
        confirm.items = items;
        confirm.packages = packages;
        confirm.source = source;
        confirm.active = true;
    }
    Connections {
        target: Storage
        function onPlanned(ids, packages) {
            page.ask(page.otherChosen.filter(item => item.kind !== "orphan" || ids.includes(item.id)), packages, deleteButton);
        }
        function onItemsChanged() { page.forget(); }
        function onErrorChanged() { if (Storage.error) toCleanup.restart(); }
    }
    Timer { // The buttons are below the section that tells how it goes
        id: toCleanup
        interval: 40 // It gets its place first
        onTriggered: page.contentY = Math.max(0, Math.min(cleanup.mapToItem(page.contentItem, 0, 0).y - 8, page.contentHeight - page.height))
    }

    // The bar

    readonly property var parts: {
        const c = Storage.categories, disk = Storage.disk;
        if (!disk) return [];
        const now = Storage.folders === null ? Storage.progress : null; // The first count shows what it has so far
        const counted = c.files !== undefined, files = c.files ?? now?.files ?? 0, projects = c.projects ?? now?.projects ?? 0;
        const programs = (c["system programs"] ?? 0) + (c["home programs"] ?? 0), docker = c.docker ?? 0, cache = c.cache ?? 0;
        const known = programs + docker + cache + projects + files;
        return [
            { name: Translation.tr("Apps"), size: programs, color: Theme.blue },
            { name: "Docker", size: docker, color: Theme.green },
            { name: Translation.tr("Cache"), size: cache, color: Theme.indigo },
            { name: Translation.tr("Projects"), size: projects, color: Theme.orange },
            { name: Translation.tr("My files"), size: files, color: Theme.purple },
            { name: counted ? Translation.tr("System and other") : Translation.tr("Not counted yet"), size: Math.max(0, disk.used - known), color: Theme.gray },
            { name: Translation.tr("Free space"), size: disk.free, color: Theme.track }
        ].filter(part => part.size > 0 || part.color === Theme.track);
    }
    readonly property real reserved: Storage.disk ? Storage.disk.total - Storage.disk.used - Storage.disk.free : 0
    function when(time: real): string {
        const date = new Date(time);
        return Translation.tr("%1 at %2").arg(date.toLocaleDateString(Translation.locale, Locale.ShortFormat)).arg(Translation.locale.toString(date, Config.options.time.format));
    }

    component ErrorText: StyledText {
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        visible: text !== ""
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        font.pixelSize: Appearance.font.pixelSize.smaller
        color: Appearance.colors.colError
    }

    ContentSection {
        icon: "hard_drive"
        title: Translation.tr("Disk")

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 12
            StyledText {
                Layout.leftMargin: 8
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: Storage.disk ? Translation.tr("%1 free of %2").arg(Storage.size(Storage.disk.free)).arg(Storage.size(Storage.disk.total)) : " "
                font.pixelSize: Appearance.font.pixelSize.larger
                color: Appearance.colors.colOnLayer1
            }
            StorageBar {
                parts: page.parts
            }
            SettingsNote {
                visible: page.reserved > 1e9
                text: Translation.tr("The file system keeps %1 more for itself").arg(Storage.size(page.reserved))
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8
            RowLayout {
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                spacing: 10
                SSpinner {
                    visible: Storage.scanning && !Storage.full
                    size: 14
                }
                SettingsNote {
                    Layout.leftMargin: 0
                    text: Storage.scanning ? (Storage.full ? Translation.tr("Counting the folders…") : Translation.tr("Looking for what you can clean…"))
                        : Storage.countedAt > 0 ? Translation.tr("Folders counted: %1").arg(page.when(Storage.countedAt)) : Translation.tr("The folders are not counted")
                }
                SButton {
                    // search: порахувати розмір папок аналіз диска оновити scan analyze disk usage
                    visible: !(Storage.scanning && Storage.full)
                    enabled: !Storage.busy && !Storage.scanning
                    text: Translation.tr("Count the folders")
                    onTriggered: Storage.scan(true)
                }
                SButton {
                    visible: Storage.scanning && Storage.full
                    text: Translation.tr("Cancel")
                    onTriggered: Storage.cancelScan()
                }
            }
            SProgressView {
                visible: Storage.scanning && Storage.full
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                // How much there is can be known only from the last time
                value: Storage.progress?.expected > 0 ? Math.min(0.99, Storage.progress.counted / Storage.progress.expected) : null
                currentValueLabel: Storage.progress ? Translation.tr("Counted: %1").arg(Storage.size(Storage.progress.counted)) : ""
                Accessible.name: Translation.tr("Counting the folders…")
            }
            ErrorText { text: Storage.scanError }
        }
    }

    // The cleanup, while it goes on and what came of it

    readonly property bool cleaning: Storage.busyCommand === "clean"
    ContentSection {
        id: cleanup
        icon: "mop"
        title: Translation.tr("Cleanup")
        visible: page.cleaning || Storage.elsewhere || Storage.result !== null || Storage.error !== ""
        Keys.onTabPressed: event => { // Qt goes to the start of the window from an item that Tab itself does not stop at
            if (activeFocus && hide.visible) hide.forceActiveFocus(Qt.TabFocusReason);
            else event.accepted = false;
        }

        SettingsWait {
            visible: Storage.elsewhere
            text: Translation.tr("A cleanup is not finished. Wait…")
        }
        ColumnLayout {
            id: going
            readonly property var ended: Object.values(Storage.steps).filter(step => step.state !== "running").length
            readonly property var now: Object.values(Storage.steps).find(step => step.state === "running")
            visible: page.cleaning
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 6
            SProgressView {
                Layout.fillWidth: true
                value: going.ended
                total: Math.max(1, Storage.stepCount)
                currentValueLabel: going.now ? Storage.titles[going.now.id] ?? "" : ""
                Accessible.name: Translation.tr("Cleanup")
            }
            SettingsNote {
                Layout.leftMargin: 0
                text: Translation.tr("If you close the window, the cleanup continues")
            }
        }
        DeviceRow {
            visible: Storage.result !== null
            readonly property var result: Storage.result
            readonly property bool failed: (result?.failures.length ?? 0) > 0
            icon: result?.cancelled ? "block" : failed ? "priority_high" : "check"
            active: !failed
            name: !result ? "" : result.cancelled ? Translation.tr("Canceled")
                : result.freed >= 1e6 ? Translation.tr("Freed: %1").arg(Storage.size(result.freed)) : Translation.tr("The free space is the same")
            status: result && failed && !result.cancelled ? Translation.tr("Completed: %1 of %2").arg(result.done).arg(result.count) : ""
            SButton {
                id: hide
                text: Translation.tr("Hide")
                onTriggered: {
                    page.forceActiveFocus(); // The button goes away
                    Storage.forgetResult();
                }
            }
            below: Repeater {
                model: Storage.result?.cancelled ? [] : Storage.result?.failures ?? []
                ErrorText {
                    required property var modelData
                    Layout.leftMargin: 0
                    text: modelData.text
                    color: modelData.failed ? Appearance.colors.colError : Appearance.colors.colSubtext
                }
            }
        }
        ErrorText { text: Storage.error }
    }

    ContentSection {
        icon: "cleaning_services"
        title: Translation.tr("Safe to clean")

        SettingsNote {
            text: Translation.tr("The system and the apps create caches again when they need them")
        }
        Repeater {
            model: ["system", "caches"].filter(source => Storage.problems[source])
            ErrorText {
                required property string modelData
                text: Storage.problems[modelData] ? Storage.say(Storage.problems[modelData]) : "" // The list is emptied before this goes
            }
        }
        SettingsWait {
            visible: page.safeItems.length === 0 && (Storage.scanning || !Storage.loaded)
            text: Translation.tr("Wait…")
        }
        SContentUnavailable {
            visible: page.safeItems.length === 0 && Storage.loaded && !Storage.scanning
            Layout.fillWidth: true
            icon: "check_circle"
            title: Translation.tr("Nothing to clean")
        }
        Repeater {
            model: ScriptModel {
                values: page.safeItems
                objectProp: "id"
            }
            StorageRow {
                required property var modelData
                Layout.fillWidth: true
                item: modelData
                chosen: !page.refused[modelData.id] && !modelData.blocked
                onPicked: on => page.refused = Object.assign({}, page.refused, { [modelData.id]: !on })
            }
        }
        RowLayout {
            visible: page.safeItems.length > 0
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 10
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: page.safeChosen.length > 0 ? Translation.tr("Selected: %1").arg(page.total(page.safeChosen)) : Translation.tr("Nothing is selected")
                color: Appearance.colors.colSubtext
            }
            SButton {
                // search: очистити кеш звільнити місце pacman npm uv docker журнал дампи clean cache free up space journal
                id: cleanButton
                buttonStyle: "borderedProminent"
                enabled: page.safeChosen.length > 0 && !Storage.busy
                working: page.cleaning
                text: Translation.tr("Clean…")
                onTriggered: page.ask(page.safeChosen, [], cleanButton)
            }
        }
    }

    ContentSection {
        icon: "rule"
        title: Translation.tr("Make sure that you do not need it")

        SettingsNote {
            text: Translation.tr("These items can be necessary, so nothing is selected. After you delete them, you cannot restore them.")
        }
        SettingsNote {
            text: ({
                stopped: Translation.tr("Docker is stopped, so its images and volumes are not shown"),
                remote: Translation.tr("Docker works on a different computer, so its images and volumes are not shown"),
                failed: Storage.problems.docker ? Storage.say(Storage.problems.docker) : Translation.tr("Docker does not show its images and volumes")
            })[Storage.docker] ?? ""
        }
        Repeater {
            model: ["packages", "flatpak", "trash"].filter(source => Storage.problems[source])
            ErrorText {
                required property string modelData
                text: Storage.problems[modelData] ? Storage.say(Storage.problems[modelData]) : "" // The list is emptied before this goes
            }
        }
        Repeater {
            model: page.kind("trash")
            StorageRow {
                required property var modelData
                Layout.fillWidth: true
                item: modelData
                chosen: page.chosen[modelData.id] === true
                onPicked: on => page.choose([modelData], on)
            }
        }
        StorageGroup {
            title: Translation.tr("Folders in ~/.cache")
            note: Translation.tr("Apps that are not in the list above keep their files here")
            items: page.kind("cache")
            chosen: page.chosen
            onEdited: (items, on) => page.choose(items, on)
        }
        StorageGroup {
            title: Translation.tr("Docker images without a container")
            note: Translation.tr("The size is the part that no other image uses")
            items: page.kind("image")
            chosen: page.chosen
            onEdited: (items, on) => page.choose(items, on)
        }
        StorageGroup {
            title: Translation.tr("Stopped Docker containers")
            note: Translation.tr("The volumes of a container stay")
            items: page.kind("container")
            chosen: page.chosen
            onEdited: (items, on) => page.choose(items, on)
        }
        StorageGroup {
            title: Translation.tr("Docker volumes without a container")
            note: Translation.tr("Volumes hold the data of apps, for example databases")
            items: page.kind("volume")
            chosen: page.chosen
            onEdited: (items, on) => page.choose(items, on)
        }
        StorageGroup {
            title: Translation.tr("Packages that no other package needs")
            note: Translation.tr("They were installed for other packages. If you use one of them yourself, keep it")
            items: page.kind("orphan")
            chosen: page.chosen
            onEdited: (items, on) => page.choose(items, on)
        }
        StorageGroup {
            title: Translation.tr("Data of deleted Flatpak apps")
            note: Translation.tr("Settings and files of apps that are not installed")
            items: page.kind("app-data")
            chosen: page.chosen
            onEdited: (items, on) => page.choose(items, on)
        }
        RowLayout {
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 10
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: page.otherChosen.length > 0 ? Translation.tr("Selected: %1").arg(page.total(page.otherChosen)) : Translation.tr("Nothing is selected")
                color: Appearance.colors.colSubtext
            }
            SButton {
                // search: видалити образи томи контейнери docker сироти смітник непотрібні пакети orphans images volumes containers trash
                id: deleteButton
                buttonRole: "destructive"
                enabled: page.otherChosen.length > 0 && !Storage.busy
                working: Storage.busyCommand === "plan"
                text: Translation.tr("Delete selected…")
                onTriggered: {
                    const orphans = page.otherChosen.filter(item => item.kind === "orphan").map(item => item.id);
                    if (orphans.length > 0) Storage.plan(orphans); // Then onPlanned asks
                    else page.ask(page.otherChosen, [], deleteButton);
                }

                // Here they take no room in the column of the page
                Loader {
                    id: confirm
                    property var items: []
                    property var packages: []
                    property Item source: null
                    active: false
                    sourceComponent: StorageConfirm {
                        source: confirm.source
                        items: confirm.items
                        packages: confirm.packages
                        onConfirmed: {
                            Storage.clean(items, packages);
                            page.chosen = {}; // What stays has to be chosen again
                            toCleanup.restart();
                        }
                        Component.onCompleted: present()
                        onClosed: {
                            confirm.active = false;
                            if (Storage.busy) cleanup.forceActiveFocus(); // Tab goes on to the result. The button would pull the page back when it is enabled again
                        }
                    }
                }
                SFormFocusScroller { flickable: page }
            }
        }
    }

    ContentSection {
        icon: "folder"
        title: Translation.tr("Folders")

        SettingsWait {
            visible: Storage.folders === null && Storage.progress === null && (Storage.scanning || !Storage.loaded)
            text: Translation.tr("Wait…")
        }
        SContentUnavailable {
            visible: Storage.folders === null && Storage.progress === null && Storage.loaded && !Storage.scanning
            Layout.fillWidth: true
            icon: "folder_open"
            title: Translation.tr("The folders are not counted")
            description: Translation.tr("Count them to see which ones are the largest")
        }
        StorageFolders {
            visible: Storage.folders !== null || Storage.progress !== null
        }
    }
}
