import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

/** The background of all the widgets of a board: for the pages "Widgets" and "Lock screen". */
ContentSection {
    id: root
    required property WidgetBoard board
    readonly property var saved: board.saved
    readonly property var general: board.lookOf({ options: { style: saved.style } })
    readonly property string plain: Theme.increaseContrast || Theme.reduceTransparency ? Translation.tr("The widgets are opaque while the contrast is increased or the transparency is off") : ""
    icon: "blur_on"
    title: Translation.tr("Background of the widgets")

    SettingsChoice {
        // search: тло матовий прозорий скло без тла background glass none
        title: Translation.tr("Look")
        currentValue: root.saved.style
        onSelected: newValue => root.saved.style = newValue
        options: [
            { displayName: Translation.tr("Frosted look"), icon: "blur_on", value: "material" },
            { displayName: Translation.tr("Transparent look"), icon: "water_drop", value: "clear" },
            { displayName: Translation.tr("No background"), icon: "hide_source", value: "none" }
        ]
    }
    SettingsSlider {
        // search: прозорість непрозорість віджетів opacity widgets
        shown: root.saved.style !== "none"
        enabled: !root.plain
        icon: "opacity"
        label: Translation.tr("Transparency")
        note: root.plain || (Theme.dark && value > 26 ? Translation.tr("On a bright wallpaper widgets are darker, so that the text can be read") : "")
        value: root.general.transparency
        resettable: true
        changed: root.saved.transparency >= 0
        onEdited: newValue => root.saved.transparency = Math.round(newValue)
        onReset: root.saved.transparency = -1
    }
    SettingsSlider {
        // search: розмиття тла віджетів blur widgets
        shown: root.saved.style !== "none"
        enabled: !root.plain
        icon: "blur_on"
        label: Translation.tr("Blur")
        value: root.general.blur
        resettable: true
        changed: root.saved.blur >= 0
        onEdited: newValue => root.saved.blur = Math.round(newValue)
        onReset: root.saved.blur = -1
    }
}
