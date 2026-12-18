pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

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
                page.error = page.info.error ? Translation.tr("Couldn't change: %1").arg(page.info.error) : "";
            } catch (e) {
                page.error = Translation.tr("Couldn't read the list of apps");
            }
            page.next();
        }
    }

    component CategoryPicker: SettingsPicker {
        required property string category
        property string nothing: Translation.tr("No installed app opens these files")
        readonly property var found: page.info?.categories[category]
        readonly property string currentName: found?.apps.find(app => app.id === found.current)?.name ?? ""
        readonly property bool mixed: (found?.others.length ?? 0) > 0
        enabled: (found?.apps.length ?? 0) > 0
        options: (found?.apps ?? []).map(app => ({ displayName: app.name, value: app.id }))
        currentValue: mixed ? "" : (found?.current ?? "") // So that choosing the same app again covers every format
        placeholder: mixed ? Translation.tr("%1 and others").arg(currentName) : Translation.tr("Not chosen")
        note: found && !enabled ? nothing : mixed ? Translation.tr("Some formats open in %1. Choose an app to open them all in it.").arg(found.others.join(", ")) : ""
        onSelected: newValue => page.run(["set", category, newValue])
    }

    ContentSection {
        icon: "apps"
        title: Translation.tr("Open with")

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
        title: Translation.tr("Open at login")

        Repeater {
            model: ScriptModel {
                values: autostart.entries
                objectProp: "file"
            }
            RowLayout {
                id: entry
                required property var modelData
                spacing: 4
                SettingsOption {
                    icon: "rocket_launch"
                    label: entry.modelData.name
                    value: entry.modelData.enabled
                    onEdited: newValue => page.run(["autostart", newValue ? "on" : "off", entry.modelData.file])
                }
                RippleButton {
                    visible: entry.modelData.removable
                    implicitWidth: 28
                    implicitHeight: 28
                    padding: 0
                    buttonRadius: 14
                    Accessible.name: Translation.tr("Remove %1 from the list").arg(entry.modelData.name)
                    onClicked: page.run(["autostart", "remove", entry.modelData.file])
                    contentItem: MaterialSymbol {
                        horizontalAlignment: Text.AlignHCenter
                        text: "close"
                        iconSize: 19
                        color: Appearance.colors.colSubtext
                    }
                    StyledToolTip {
                        text: Translation.tr("Remove from the list")
                    }
                }
            }
        }
        SettingsPicker {
            // search: автозапуск автозавантаження автостарт при вході startup autostart login
            title: Translation.tr("Add an app")
            note: Translation.tr("Changes take effect the next time you log in")
            placeholder: Translation.tr("Choose…")
            currentValue: ""
            options: AppSearch.list
                .filter(app => !app.noDisplay && !autostart.entries.some(entry => entry.file === `${app.id}.desktop`))
                .map(app => ({ displayName: app.name, value: `${app.id}.desktop` }))
                .sort((a, b) => a.displayName.localeCompare(b.displayName))
            onSelected: newValue => page.run(["autostart", "add", newValue])
        }
    }
}
