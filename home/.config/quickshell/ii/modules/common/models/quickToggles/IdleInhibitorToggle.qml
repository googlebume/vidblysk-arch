import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

QuickToggleModel {
    name: Translation.tr("Keep awake")

    toggled: Idle.inhibit
    statusText: Idle.until > 0 ? Translation.tr("Until %1").arg(Translation.locale.toString(new Date(Idle.until), Config.options.time.format)) : ""
    icon: "coffee"
    mainAction: () => {
        Idle.toggleInhibit()
    }
    tooltipText: Translation.tr("Prevent sleep")
}
