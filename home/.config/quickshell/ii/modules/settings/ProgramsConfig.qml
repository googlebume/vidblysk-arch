pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.kit
import "../common/functions/bytes.js" as Bytes

ContentPage {
    id: page
    forceWidth: true
    property string source: "" // Empty: all of them
    property string order: "name"
    property bool all: false // With dependencies

    Component.onCompleted: InstalledApps.open()
    Component.onDestruction: InstalledApps.watched = false

    readonly property var sourceNames: ({
        repo: Translation.tr("Repositories"), aur: Translation.tr("AUR and own packages"), flatpak: "Flatpak", npm: "npm", uv: "uv", appimage: "AppImage",
        unknown: Translation.tr("Unknown source")
    })
    readonly property var groupNames: ({ aur: "AUR", flatpak: "Flatpak", runtime: Translation.tr("Flatpak runtimes"), npm: "npm", uv: "uv" })
    function askUpdates(): void { // Without a search nobody knows what there is
        if (!InstalledApps.appsChecked) {
            updates.wanted = true;
            InstalledApps.findUpdates();
        } else if (InstalledApps.newerCount > 0) updates.active = true;
    }
    Connections {
        target: InstalledApps
        function onSearched() {
            const wanted = updates.wanted;
            updates.wanted = false;
            if (wanted) page.askUpdates();
        }
    }
    Loader {
        id: updates
        property bool wanted: false
        active: false
        visible: false // It moves to the window
        sourceComponent: ProgramUpdates {
            names: page.groupNames
            source: updateRow.updateButton
            onConfirmed: chosen => InstalledApps.updateMany(chosen)
            Component.onCompleted: present()
            onClosed: updates.active = false
        }
    }
    function sizeText(bytes: var): string {
        return bytes === null ? Translation.tr("Unknown") : Bytes.format(bytes, Translation.tr, Translation.locale);
    }

    // Sorted once, not for every typed letter
    readonly property var sorted: {
        const items = InstalledApps.items.map(item => ({ item: item, text: `${item.title}\n${item.name}`.toLowerCase(), key: item.title.replace(/^[^0-9A-Za-zА-яҐґЄєІіЇї]+/, "") })); // @scope/name of npm goes by the scope
        const byName = (a, b) => a.key.localeCompare(b.key);
        const number = page.order === "size" ? row => row.item.size ?? -1 : row => row.item.first ?? row.item.updated ?? 0;
        return items.sort(page.order === "name" ? byName : (a, b) => number(b) - number(a) || byName(a, b));
    }
    readonly property string query: search.text.trim().toLowerCase()
    readonly property var matching: {
        const rows = sorted.filter(row => source === "" || (source === "updates" ? InstalledApps.versions[row.item.id] !== undefined : row.item.source === source));
        const found = query === "" ? rows : rows.filter(row => row.text.includes(query));
        const misspelled = query !== "" && Config.options.search.sloppy && !found.some(row => all || row.item.app);
        return (misspelled ? Levendist.search(rows, query, row => row.text) : found).map(row => row.item);
    }
    readonly property var rows: all ? matching : matching.filter(item => item.app)

    ContentSection {
        icon: "deployed_code"
        // search: пакети пакунки список packages list
        title: Translation.tr("Search and updates")

        SSearchField {
            id: search
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            prompt: Translation.tr("Name of an app or a package")
            onKeyPressed: event => {
                if (event.key !== Qt.Key_Down || page.rows.length === 0) return;
                event.accepted = true;
                programs.enter();
            }
        }
        RowLayout {
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 8
            SettingsMenu {
                // search: фільтр репозиторій aur flatpak npm uv appimage filter repository
                title: Translation.tr("Source")
                choices: [
                    { displayName: Translation.tr("All sources"), value: "" },
                    ...Object.keys(page.sourceNames).filter(name => InstalledApps.items.some(item => item.source === name)).map(name => ({ displayName: page.sourceNames[name], value: name })),
                    { displayName: Translation.tr("With updates"), value: "updates" }
                ]
                current: choices.findIndex(choice => choice.value === page.source)
                onPicked: index => page.source = choices[index].value
            }
            SettingsMenu {
                // search: сортувати впорядкувати розмір дата sort size date
                title: Translation.tr("Order")
                choices: [
                    { displayName: Translation.tr("By name"), value: "name" },
                    { displayName: Translation.tr("By size"), value: "size" },
                    { displayName: Translation.tr("By installation date"), value: "date" }
                ]
                current: choices.findIndex(choice => choice.value === page.order)
                onPicked: index => page.order = choices[index].value
            }
        }
        SettingsSwitch {
            // search: залежності бібліотеки dependencies libraries
            text: Translation.tr("Show dependencies too")
            value: page.all
            onEdited: newValue => page.all = newValue
        }
        DeviceRow {
            id: updateRow
            readonly property int count: InstalledApps.newerCount
            readonly property var problems: Object.keys(InstalledApps.updateErrors)
            readonly property bool roomy: width > 560 * Math.max(1, Theme.textScale) // Else the buttons go under the text
            readonly property Item updateButton: (wide.item ?? narrow.item)?.main ?? null
            icon: "deployed_code_update"
            active: count > 0
            name: InstalledApps.searching ? Translation.tr("Checking…") : !InstalledApps.appsChecked ? Translation.tr("Updates are not checked") : Translation.tr("App updates available: %1").arg(count)
            error: problems.length > 0
            status: problems.length > 0 ? problems.map(source => `${source === "pacman" ? Translation.tr("Repositories") : page.groupNames[source] ?? source}: ${InstalledApps.updateErrors[source]}`).join("\n")
                : !InstalledApps.appsChecked || InstalledApps.checkedAt === 0 ? ""
                : Translation.tr("Last check: %1 at %2").arg(Translation.locale.toString(new Date(InstalledApps.checkedAt), "d MMM")).arg(Translation.locale.toString(new Date(InstalledApps.checkedAt), Config.options.time.format))
            below: Column { // Unlike a layout it is empty again when the last row hides
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight // Without it a layout takes the old height instead of 0
                spacing: 8
                Loader {
                    id: narrow
                    active: !updateRow.roomy
                    visible: active
                    sourceComponent: updateButtons
                }
                Repeater {
                    model: [...(InstalledApps.terminalState ? [InstalledApps.terminalState] : []), ...InstalledApps.progress]
                    ProgramProgress {
                        required property var modelData
                        width: parent.width
                        entry: modelData
                        name: page.groupNames[modelData.group]
                    }
                }
            }
            Loader {
                id: wide
                active: updateRow.roomy
                visible: active
                sourceComponent: updateButtons
            }
        }
        Component {
            id: updateButtons
            Grid {
                readonly property alias main: updateButton
                columns: updateRow.roomy || findButton.implicitWidth + spacing + updateButton.implicitWidth <= updateRow.width - 38 ? 2 : 1
                spacing: 6
                SButton {
                    id: findButton
                    // search: оновлення перевірити updates check
                    working: InstalledApps.searching
                    text: Translation.tr("Find updates")
                    onTriggered: InstalledApps.findUpdates()
                }
                SButton {
                    // search: оновити всі програми update all apps aur flatpak npm uv
                    id: updateButton
                    buttonStyle: updateRow.count > 0 ? "borderedProminent" : "bordered"
                    enabled: !InstalledApps.searching && !InstalledApps.busy && !InstalledApps.terminalRuns && (updateRow.count > 0 || !InstalledApps.appsChecked)
                    text: Translation.tr("Update apps…")
                    onTriggered: page.askUpdates()
                }
            }
        }
        SettingsLink { // Arch updates them only as a whole
            visible: InstalledApps.withSystem > 0
            icon: "computer"
            label: Translation.tr("Apps that update together with the system: %1").arg(InstalledApps.withSystem)
            page: "about"
            target: Translation.tr("Updates")
        }
        SettingsWait { // Its own row says it too. This one is for an action that began before the window was opened
            visible: InstalledApps.busyId !== "" && InstalledApps.busyId !== "all" && programs.openId !== InstalledApps.busyId
            text: (InstalledApps.busyCommand === "update" ? Translation.tr("Updating %1…") : Translation.tr("Deleting %1…")).arg(InstalledApps.titleOf(InstalledApps.busyId))
        }
        SettingsNote {
            visible: InstalledApps.notice !== null && programs.openId !== InstalledApps.notice.id
            text: InstalledApps.notice ? [InstalledApps.notice.title, InstalledApps.notice.text].filter(part => part).join(": ") : ""
            color: InstalledApps.notice?.error ? Appearance.colors.colError : Appearance.colors.colSubtext
        }
        SettingsNote {
            visible: text !== ""
            text: Object.values(InstalledApps.errors).join("\n")
            color: Appearance.colors.colError
        }
    }

    SettingsWait {
        visible: !InstalledApps.loaded && InstalledApps.items.length === 0
        text: Translation.tr("Reading the list of apps…")
    }

    ContentSection {
        visible: InstalledApps.loaded || InstalledApps.items.length > 0
        title: Translation.tr("Shown: %1, %2").arg(page.rows.length).arg(page.sizeText(page.rows.reduce((sum, item) => sum + (item.gone ? 0 : item.size ?? 0), 0)))

        ProgramList {
            id: programs
            visible: page.rows.length > 0
            page: page
            rows: page.rows
            sourceNames: page.sourceNames
            sizeText: page.sizeText
            onTyped: text => {
                search.input.forceActiveFocus(Qt.OtherFocusReason); // Another reason would select the letter, and the next one would replace it
                search.setText(text);
                search.input.cursorPosition = text.length;
                page.contentY = 0;
            }
            onLeavingUp: {
                search.input.forceActiveFocus(Qt.ShortcutFocusReason);
                page.contentY = 0;
            }
        }
        SContentUnavailable {
            visible: page.rows.length === 0
            Layout.fillWidth: true
            variant: page.query !== "" ? "search" : ""
            searchText: search.text.trim()
            icon: page.query !== "" ? "search" : "deployed_code"
            title: page.query !== "" ? Translation.tr("No results for “%1”").arg(search.text.trim()) : Translation.tr("There are no such apps")
            description: page.matching.length > 0 ? Translation.tr("Dependencies with this name: %1").arg(page.matching.length)
                : page.source !== "" ? Translation.tr("Only one source is selected") : page.query !== "" ? Translation.tr("Examine the spelling, or enter a part of the name") : ""
            SButton { // One, so that the search of the settings does not take its text for a setting
                visible: page.matching.length > 0 || page.source !== ""
                text: page.matching.length > 0 ? Translation.tr("Show dependencies too") : Translation.tr("Show all sources")
                onTriggered: {
                    if (page.matching.length > 0) page.all = true;
                    else page.source = "";
                }
            }
        }
    }
}
