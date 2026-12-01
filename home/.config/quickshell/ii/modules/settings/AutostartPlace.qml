import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

/**
 * Where an app opens after login: on its last workspaces, on a certain one or in the Dock. See services/WindowPlaces.qml.
 */
Flow {
    id: root
    required property string file // Of the autostart entry
    required property string name

    readonly property string place: String(Array.from(Config.options.autostart.places).find(entry => entry.file === file)?.place ?? "")
    readonly property bool inBackground: place === "background"
    property string workspace: "" // The choice comes back after "In the background". `inBackground` may be a step behind here
    onPlaceChanged: if (place !== "background") workspace = place
    readonly property int count: Math.max(10, Number(workspace) || 0)

    function choose(place: string): void {
        const others = Array.from(Config.options.autostart.places).filter(entry => entry.file !== root.file);
        Config.options.autostart.places = place === "" ? others : [...others, { file: root.file, place }];
    }

    spacing: 8

    SPicker {
        pickerStyle: "segmented"
        text: Translation.tr("Where %1 opens").arg(root.name)
        labelsHidden: true
        options: [{ text: Translation.tr("On a workspace"), tag: false }, { text: Translation.tr("In the background"), tag: true }]
        selection: root.inBackground
        onPicked: tag => root.choose(tag ? "background" : root.workspace)
    }
    SettingsMenu {
        visible: !root.inBackground
        width: 190
        title: Translation.tr("Workspace for %1").arg(root.name)
        choices: [{ displayName: Translation.tr("Last used"), value: "" },
            ...Array.from({ length: root.count }, (_, index) => ({ displayName: Translation.tr("Workspace %1").arg(index + 1), value: String(index + 1) }))]
        current: choices.findIndex(choice => choice.value === root.place)
        onPicked: index => root.choose(choices[index].value)
    }
}
