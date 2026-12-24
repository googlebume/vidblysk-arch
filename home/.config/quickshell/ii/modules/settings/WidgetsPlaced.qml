pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.services
import qs.modules.common.widgets

/** The widgets of a board. The options of the chosen one are shown below by a WidgetSection. */
ContentSection {
    id: root
    required property WidgetBoard board
    property string wanted: "" // The id of the widget whose options are below
    readonly property var placed: Object.values(board.known)
    readonly property string chosen: placed.some(entry => entry.id === wanted) ? wanted : placed[0]?.id ?? ""
    shown: placed.length > 0
    icon: "tune"
    title: Translation.tr("Widget options")

    Repeater {
        model: ScriptModel { values: root.placed.map(entry => entry.id) }
        SettingsLink {
            required property string modelData
            readonly property var entry: root.board.known[modelData] ?? null
            icon: root.board.types[entry?.type]?.icon ?? ""
            label: root.board.types[entry?.type]?.name ?? ""
            note: [root.board.variantOf(entry), entry ? root.board.sizeNames[root.board.sizeOf(entry)] ?? Translation.tr("Custom size") : "", Quickshell.screens.length > 1 ? entry?.screen : ""].filter(text => text).join(", ")
            symbol: "check"
            symbolShown: root.chosen === modelData
            role: Accessible.RadioButton
            Accessible.checkable: true
            Accessible.checked: root.chosen === modelData
            onClicked: root.wanted = modelData
        }
    }
}
