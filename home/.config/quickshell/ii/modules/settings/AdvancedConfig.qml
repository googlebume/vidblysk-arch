pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true
    readonly property var theming: Config.options.appearance.wallpaperTheming
    readonly property var terminal: theming.terminalGenerationProps

    // Colors are only written when they are generated, so do it again with the new settings
    function regenerate(): void {
        if (page.theming.enableAppsAndShell) regenerateTimer.restart();
    }
    Timer {
        id: regenerateTimer
        interval: 700
        onTriggered: Quickshell.execDetached([Directories.wallpaperSwitchScriptPath, "--mode", Appearance.m3colors.darkmode ? "dark" : "light", "--noswitch"])
    }

    ContentSection {
        icon: "colors"
        title: Translation.tr("Colors from the wallpaper")

        SettingsOption {
            // search: тема matugen gtk kde material color generation wallpaper theming shell apps
            icon: "format_paint"
            label: Translation.tr("Match app colors to the wallpaper")
            note: Translation.tr("When off, apps and the terminal keep their current colors")
            value: page.theming.enableAppsAndShell
            onEdited: newValue => {
                page.theming.enableAppsAndShell = newValue;
                page.regenerate();
            }
        }
        SettingsOption {
            // search: консоль kitty terminal colors
            icon: "terminal"
            label: Translation.tr("Color the terminal")
            enabled: page.theming.enableAppsAndShell
            value: page.theming.enableTerminal
            onEdited: newValue => {
                page.theming.enableTerminal = newValue;
                if (newValue) page.regenerate();
            }
        }
    }

    ContentSection {
        icon: "terminal"
        title: Translation.tr("Terminal colors")
        enabled: page.theming.enableAppsAndShell && page.theming.enableTerminal

        SettingsOption {
            // search: чорний темний термінал dark mode terminal
            icon: "dark_mode"
            label: Translation.tr("Always dark")
            note: Translation.tr("Even when the system uses the light theme")
            value: page.terminal.forceDarkMode
            onEdited: newValue => {
                page.terminal.forceDarkMode = newValue;
                page.regenerate();
            }
        }
        SettingsSlider {
            // search: контраст яскравість тексту foreground boost contrast
            icon: "format_color_text"
            label: Translation.tr("Text contrast")
            note: Translation.tr("The higher it is, the more the text stands out")
            stepSize: 5
            value: page.terminal.termFgBoost * 100
            onCommitted: newValue => {
                page.terminal.termFgBoost = newValue / 100;
                page.regenerate();
            }
        }
        SettingsSlider {
            // search: гармонія відтінок акцент harmony hue
            icon: "invert_colors"
            label: Translation.tr("Blend with the wallpaper color")
            note: Translation.tr("0% keeps the usual red, green and blue")
            stepSize: 5
            value: page.terminal.harmony * 100
            onCommitted: newValue => {
                page.terminal.harmony = newValue / 100;
                page.regenerate();
            }
        }
        SettingsSlider {
            // search: гармонія поріг відтінок harmonize threshold hue
            icon: "gradient"
            label: Translation.tr("Largest hue shift")
            note: Translation.tr("Keeps colors recognizable, so that red doesn't turn green")
            enabled: page.terminal.harmony > 0
            to: 180
            stepSize: 5
            format: v => `${Math.round(v)}°`
            value: page.terminal.harmonizeThreshold
            onCommitted: newValue => {
                page.terminal.harmonizeThreshold = newValue;
                page.regenerate();
            }
        }
    }

    ContentSection {
        icon: "monitoring"
        title: Translation.tr("Background activity")

        SettingsOption {
            // search: pacman пакунки checkupdates updates check background
            icon: "deployed_code_update"
            label: Translation.tr("Check for system updates")
            note: Translation.tr("Only counts them for the page “%1”, installs nothing").arg(Translation.tr("About"))
            value: Config.options.updates.enableCheck
            onEdited: newValue => Config.options.updates.enableCheck = newValue
        }
        SettingsSlider {
            // search: інтервал оновлень частота updates interval
            icon: "update"
            label: Translation.tr("Check every")
            enabled: Config.options.updates.enableCheck
            from: 1
            to: 24
            format: v => Translation.tr("%1 h").arg(Math.round(v))
            value: Config.options.updates.checkInterval / 60
            onCommitted: newValue => Config.options.updates.checkInterval = newValue * 60
        }
        SettingsSlider {
            // search: графік процесор пам'ять історія graph history length cpu ram
            icon: "show_chart"
            label: Translation.tr("Length of the load graphs")
            note: Translation.tr("How many measurements the processor and memory graphs show. Now it's about %1 min.").arg(Math.max(1, Math.round(value * Config.options.resources.updateInterval / 60000)))
            from: 20
            to: 200
            stepSize: 10
            format: v => `${Math.round(v)}`
            value: Config.options.resources.historyLength
            onCommitted: newValue => Config.options.resources.historyLength = newValue
        }
    }

    ContentSection {
        icon: "category"
        title: Translation.tr("App icons in the menu bar")

        SettingsOption {
            // search: трей лоток неактивні пасивні tray passive icons
            icon: "visibility_off"
            label: Translation.tr("Hide inactive icons")
            note: Translation.tr("Leaves out icons that the app itself marks as unimportant")
            value: Config.options.tray.filterPassive
            onEdited: newValue => Config.options.tray.filterPassive = newValue
        }
        SettingsOption {
            // search: трей лоток ідентифікатор tray item id tooltip
            icon: "tag"
            label: Translation.tr("Show icon identifiers")
            note: Translation.tr("Adds the name used in the settings file to the tooltip of an icon")
            value: Config.options.tray.showItemId
            onEdited: newValue => Config.options.tray.showItemId = newValue
        }
    }

    ContentSection {
        icon: "block"
        title: Translation.tr("Apps that conflict with the shell")

        SettingsOption {
            // search: конфлікт mako dunst сповіщення conflict killer notification daemon
            icon: "notifications_off"
            label: Translation.tr("Close other notification services")
            note: Translation.tr("mako and dunst intercept notifications. When off, the shell asks at startup.")
            value: Config.options.conflictKiller.autoKillNotificationDaemons
            onEdited: newValue => Config.options.conflictKiller.autoKillNotificationDaemons = newValue
        }
        SettingsOption {
            // search: конфлікт kded6 kde трей лоток conflict killer tray
            icon: "layers_clear"
            label: Translation.tr("Close the KDE service that takes the icons")
            note: Translation.tr("kded6 makes app icons disappear from the menu bar. When off, the shell asks at startup.")
            value: Config.options.conflictKiller.autoKillTrays
            onEdited: newValue => Config.options.conflictKiller.autoKillTrays = newValue
        }
    }
}
