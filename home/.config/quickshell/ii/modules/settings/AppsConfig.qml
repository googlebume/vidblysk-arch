pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

ContentPage {
    id: page
    forceWidth: true

    property var info: null // See scripts/default_apps.py
    property var queue: []
    property string error: ""
    function run(args: list<string>): void {
        page.queue = [...page.queue, args];
        next();
    }
    function next(): void {
        if (script.running || page.queue.length === 0) return;
        script.command = [Quickshell.shellPath("scripts/default_apps.py"), ...page.queue[0]];
        page.queue = page.queue.slice(1);
        script.running = true;
    }
    Component.onCompleted: run(["list"])

    Process {
        id: script
        stdout: StdioCollector {
            id: output
        }
        onExited: {
            try {
                page.info = JSON.parse(output.text);
                page.error = page.info.error ? Translation.tr("Cannot change: %1").arg(page.info.error) : "";
            } catch (e) {
                page.error = Translation.tr("Cannot read the list of apps");
            }
            page.next();
        }
    }

    component CategoryPicker: SettingsPicker {
        required property string category
        property string nothing: Translation.tr("No installed app can open these files")
        readonly property var found: page.info?.categories[category]
        readonly property string currentName: found?.apps.find(app => app.id === found.current)?.name ?? ""
        readonly property bool mixed: (found?.others.length ?? 0) > 0
        enabled: (found?.apps.length ?? 0) > 0
        options: (found?.apps ?? []).map(app => ({ displayName: app.name, value: app.id }))
        currentValue: mixed ? "" : (found?.current ?? "") // So that choosing the same app again covers every format
        placeholder: mixed ? Translation.tr("%1 and others").arg(currentName) : Translation.tr("Not selected")
        note: found && !enabled ? nothing : mixed ? Translation.tr("%1 opens some of the formats. Select one app to open them all.").arg(found.others.join(", ")) : ""
        onSelected: newValue => page.run(["set", category, newValue])
    }

    SettingsWait {
        visible: page.info === null && page.error === ""
        text: Translation.tr("Wait…")
    }

    ContentSection {
        icon: "apps"
        title: Translation.tr("Default apps")

        CategoryPicker {
            // search: інтернет посилання вебсайти chrome firefox web browser links default
            title: Translation.tr("Web browser")
            category: "browser"
        }
        CategoryPicker {
            // search: електронна пошта листи email mail mailto
            title: Translation.tr("Email")
            category: "mail"
            nothing: Translation.tr("No email app is installed")
        }
        CategoryPicker {
            // search: файловий менеджер папки теки dolphin file manager folders
            title: Translation.tr("Folders")
            category: "files"
        }
        CategoryPicker {
            // search: текстовий редактор код нотатки text editor code txt
            title: Translation.tr("Text files")
            category: "text"
        }
        CategoryPicker {
            // search: документи pdf documents reader viewer
            title: Translation.tr("PDF documents")
            category: "pdf"
        }
        CategoryPicker {
            // search: розпакувати zip rar 7z tar archive extract
            title: Translation.tr("Archives")
            category: "archives"
        }
    }

    ContentSection {
        icon: "perm_media"
        title: Translation.tr("Media files")

        CategoryPicker {
            // search: фото картинки перегляд png jpg images photos pictures viewer
            title: Translation.tr("Images")
            category: "images"
        }
        CategoryPicker {
            // search: фільми плеєр програвач mp4 mkv video movies player
            title: Translation.tr("Video")
            category: "video"
        }
        CategoryPicker {
            // search: аудіо пісні плеєр програвач mp3 flac music audio player
            title: Translation.tr("Music")
            category: "music"
        }
    }

    SettingsNote {
        visible: page.error !== ""
        text: page.error
        color: Appearance.colors.colError
    }

    ContentSection {
        id: autostart
        readonly property var entries: page.info?.autostart.entries ?? []
        visible: page.info?.autostart.available ?? false
        icon: "rocket_launch"
        // search: запускати автозапуск login
        title: Translation.tr("Open after login")

        Repeater {
            model: ScriptModel {
                values: autostart.entries
                objectProp: "file"
            }
            ColumnLayout {
                id: entry
                required property var modelData
                Layout.fillWidth: true
                spacing: 4
                RowLayout {
                    spacing: 4
                    SettingsOption {
                        icon: "rocket_launch"
                        label: entry.modelData.name
                        value: entry.modelData.enabled
                        onEdited: newValue => page.run(["autostart", newValue ? "on" : "off", entry.modelData.file])
                    }
                    SettingsAction {
                        visible: entry.modelData.removable
                        icon: "close"
                        intent: "destructive"
                        name: Translation.tr("Remove from the list")
                        label: Translation.tr("Remove %1 from the list").arg(entry.modelData.name)
                        onTriggered: {
                            place.item?.choose("");
                            page.run(["autostart", "remove", entry.modelData.file]);
                        }
                    }
                }
                Loader { // Entries of the system are services without windows
                    id: place
                    Layout.fillWidth: true
                    Layout.leftMargin: 36 // Under the name
                    Layout.rightMargin: 8
                    Layout.bottomMargin: 6
                    active: entry.modelData.removable
                    visible: active && entry.modelData.enabled
                    sourceComponent: AutostartPlace {
                        file: entry.modelData.file
                        name: entry.modelData.name
                    }
                }
            }
        }
        SettingsNote {
            // search: робочий простір воркспейс фон згорнуто після вимкнення workspace background minimized restore
            visible: autostart.entries.some(entry => entry.removable && entry.enabled)
            text: Translation.tr("“Last used” opens each window on its workspace from before the shutdown. In the background, windows wait in the Dock.")
        }
        SettingsPicker {
            // search: автозапуск автозавантаження автостарт при вході startup autostart login
            title: Translation.tr("Add an app")
            note: Translation.tr("The changes apply after the next login")
            placeholder: Translation.tr("Select…")
            currentValue: ""
            options: AppSearch.list
                .filter(app => !app.noDisplay && !autostart.entries.some(entry => entry.file === `${app.id}.desktop`))
                .map(app => ({ displayName: app.name, value: `${app.id}.desktop` }))
                .sort((a, b) => a.displayName.localeCompare(b.displayName))
            onSelected: newValue => page.run(["autostart", "add", newValue])
        }
    }
}
