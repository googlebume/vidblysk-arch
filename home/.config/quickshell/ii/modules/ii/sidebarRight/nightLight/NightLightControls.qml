import qs.services
import qs.modules.common
import qs.modules.ii.sidebarRight
import QtQuick
import qs.kit

/** Night light: now, automatic, how warm. In the dialog of the sidebar and in the menus of the desktop widgets. */
DialogSection {
    id: root
    readonly property real warmest: 1200
    readonly property real coldest: 6500
    title: Translation.tr("Night light")
    DialogSwitch {
        icon: "bedtime"
        tint: Theme.green
        text: Translation.tr("Turn on now")
        source: Hyprsunset.temperatureActive
        onToggled: on => Hyprsunset.toggleTemperature(on)
    }
    DialogSwitch {
        icon: "night_sight_auto"
        tint: Theme.green
        text: Translation.tr("Automatic")
        source: Config.options.light.night.automatic
        onToggled: on => Config.options.light.night.automatic = on
    }
    DialogLevel { // To the right it is warmer, so the numbers go down
        title: Translation.tr("Intensity")
        readonly property real kelvin: Config.options.light.night.colorTemperature
        source: (root.coldest - kelvin) / (root.coldest - root.warmest)
        note: `${Math.round(kelvin)} K`
        onMoved: at => Config.options.light.night.colorTemperature = Math.round(root.coldest - at * (root.coldest - root.warmest))
    }
}
