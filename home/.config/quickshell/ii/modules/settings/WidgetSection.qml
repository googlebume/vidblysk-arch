pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

/** The options of one widget of the desktop, made from DesktopWidgets.optionsOf(type) as in WidgetOptions.qml. Size and removing go through the shell: it knows where there is room, and Ctrl+Z there takes them back. */
ContentSection {
    id: root
    required property string itemId
    readonly property var entry: DesktopWidgets.known[itemId] ?? null
    readonly property string type: entry?.type ?? ""
    readonly property var values: DesktopWidgets.valuesOf(entry)
    readonly property var options: DesktopWidgets.optionsFor(entry)
    title: DesktopWidgets.types[type]?.name ?? ""

    function set(key: string, value: var): void { DesktopWidgets.setOptions(itemId, { [key]: value }); }
    function tell(...words): void { Quickshell.execDetached(["qs", "-p", Quickshell.shellPath("shell.qml"), "ipc", "call", "desktopWidgets", ...words]); }

    SettingsChoice {
        readonly property var sizes: DesktopWidgets.types[root.type]?.sizes ?? []
        readonly property string now: DesktopWidgets.sizeOf(root.entry) // "": one of its own, set by the corner of the widget
        readonly property var free: sizes.filter(size => size === now || DesktopWidgets.fits(root.itemId, size))
        title: Translation.tr("Size")
        note: now === "" ? Translation.tr("Its own size, set by dragging the corner of the widget") : free.length < sizes.length ? Translation.tr("There is no room on the desktop for the other sizes") : ""
        currentValue: now
        options: free.map(size => ({ displayName: DesktopWidgets.sizeNames[size], value: size }))
        onSelected: size => root.tell("resize", root.itemId, size)
    }
    Repeater {
        model: root.options.length
        Loader {
            id: row
            required property int index
            readonly property var option: root.options[index] ?? {}
            readonly property var value: root.values[option.key]
            Layout.fillWidth: true
            sourceComponent: ({ "switch": toggle, choice, text: field, many: option.choices?.[0]?.icon ? chips : many, number, file })[option.kind] ?? null

            Component {
                id: toggle
                SettingsOption { label: row.option.name; note: row.option.note ?? ""; value: row.value === true; onEdited: to => root.set(row.option.key, to) }
            }
            Component {
                id: choice
                SettingsChoice {
                    title: row.option.name
                    note: row.option.note ?? ""
                    currentValue: row.value
                    options: row.option.choices.map(c => ({ displayName: c.name, icon: c.icon ?? "", value: c.value }))
                    onSelected: to => root.set(row.option.key, to)
                }
            }
            Component {
                id: many
                ContentSubsection {
                    title: row.option.name
                    note: row.option.note ?? ""
                    SPicker {
                        readonly property real naturalWidth: implicitWidth
                        Layout.leftMargin: 8
                        Layout.rightMargin: 8
                        text: row.option.name
                        labelsHidden: true
                        pickerStyle: "segmented"
                        multiple: true
                        options: row.option.choices.map(c => ({ text: c.name, tag: c.value }))
                        selections: row.value
                        onPicked: {
                            root.set(row.option.key, Array.from(selections));
                            selections = Qt.binding(() => row.value);
                        }
                    }
                }
            }
            Component {
                id: chips
                ContentSubsection {
                    title: row.option.name
                    note: row.option.note ?? ""
                    ChipPicker {
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        Layout.rightMargin: 8
                        label: row.option.name
                        choices: row.option.choices
                        selections: row.value
                        onPicked: list => root.set(row.option.key, list)
                    }
                }
            }
            Component {
                id: field
                SettingsField { title: row.option.name; hint: row.option.note ?? ""; value: row.value ?? ""; onEdited: to => root.set(row.option.key, to.trim()) }
            }
            Component {
                id: number
                SettingsNumber { label: row.option.name; note: row.option.note ?? ""; from: row.option.from; to: row.option.to; stepSize: row.option.step ?? 1; value: row.value; onEdited: to => root.set(row.option.key, to) }
            }
            Component {
                id: file
                ColumnLayout {
                    spacing: 8
                    SettingsField { title: row.option.name; hint: row.option.note ?? ""; value: row.value ?? ""; onEdited: to => root.set(row.option.key, to.trim()) }
                    RowLayout {
                        Layout.leftMargin: 8
                        spacing: 8
                        SButton { icon: "image"; text: Translation.tr("Choose a file…"); onTriggered: chooser.ask(row.option.key, row.value, "--getopenfilename") }
                        SButton { icon: "folder"; text: Translation.tr("Choose a folder…"); onTriggered: chooser.ask(row.option.key, row.value, "--getexistingdirectory") }
                    }
                }
            }
        }
    }
    RowLayout {
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        Item { Layout.fillWidth: true }
        SButton { text: Translation.tr("Remove the widget"); icon: "remove_circle"; intent: "destructive"; onTriggered: root.tell("remove", root.itemId) }
    }

    Process {
        id: chooser
        property string id
        property string key
        function ask(key: string, from: string, kind: string): void {
            if (running) return;
            id = root.itemId;
            chooser.key = key;
            command = ["env", "QT_QPA_PLATFORMTHEME=kde", "kdialog", kind, from || Directories.pictures.replace("file://", "")];
            running = true;
        }
        stdout: StdioCollector { id: answer }
        onExited: code => {
            const path = answer.text.trim();
            if (code === 0 && path !== "") DesktopWidgets.setOptions(id, { [key]: path });
        }
    }
}
