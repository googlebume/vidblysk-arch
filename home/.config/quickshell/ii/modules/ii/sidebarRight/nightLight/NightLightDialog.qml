import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight
import QtQuick
import Quickshell

WindowDialog {
    id: root
    property var screen: root.QsWindow.window?.screen
    property var brightnessMonitor: Brightness.getMonitorForScreen(screen)

    DialogHeader {
        id: heading
        text: Translation.tr("Eye protection")
    }

    NightLightControls {}
    DialogSection {
        title: Translation.tr("Flash protection (experimental)")
        DialogSwitch {
            icon: "filter"
            text: Translation.tr("Dim the content")
            source: HyprlandAntiFlashbangShader.enabled
            onToggled: on => on ? HyprlandAntiFlashbangShader.enable() : HyprlandAntiFlashbangShader.disable()
            SHelpTag { text: root.plain(Translation.tr("<b>Dims the content of the screen</b> when it is too bright.<br><br>Good: the effect is immediate.<br>Bad: it uses more power and can change colors.<br><br><i>This uses a Hyprland screen shader.</i>")) }
        }
        DialogSwitch {
            icon: "light_mode"
            text: Translation.tr("Change the brightness")
            source: Config.options.light.antiFlashbang.enable
            onToggled: on => Config.options.light.antiFlashbang.enable = on
            SHelpTag { text: root.plain(Translation.tr("Changes <b>the brightness of the display</b>.<br><br>Good: it uses less power and does not change colors.<br>Bad: the effect is not immediate.<br><br><i>The brightness changes after each Hyprland event.</i>")) }
        }
    }
    DialogSection {
        DialogLevel {
            title: Translation.tr("Brightness")
            source: root.brightnessMonitor?.brightness ?? 0
            enabled: (root.brightnessMonitor ?? null) !== null
            note: `${Math.round(source * 100)}%`
            onMoved: at => root.brightnessMonitor.setBrightness(at)
        }
        DialogLevel {
            title: Translation.tr("Gamma")
            from: Hyprsunset.gammaLowerLimit / 100
            source: Hyprsunset.gamma / 100
            note: `${Math.round(source * 100)}%`
            onMoved: at => Hyprsunset.setGamma(at * 100)
        }
    }

    DialogButtons {
        onDone: root.dismiss()
    }

    function plain(html: string): string { return html.replace(/<br>/g, "\n").replace(/<[^>]*>/g, ""); } // A tag of the kit is plain text
}
