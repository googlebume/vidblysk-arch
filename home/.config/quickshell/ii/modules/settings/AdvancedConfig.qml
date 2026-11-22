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
            // search: тема matugen gtk kde material color generation wallpaper theming shell apps підбирати match
            icon: "format_paint"
            label: Translation.tr("Use wallpaper colors in apps")
            note: Translation.tr("When this is off, a new wallpaper does not change the colors. Apps continue to use the light and dark theme.")
            value: page.theming.enableAppsAndShell
            onEdited: newValue => {
                page.theming.enableAppsAndShell = newValue;
                page.regenerate();
            }
        }
        SettingsOption {
            // search: консоль kitty terminal colors фарбувати
            icon: "terminal"
            label: Translation.tr("Use wallpaper colors in the terminal")
            shown: page.theming.enableAppsAndShell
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
        shown: page.theming.enableAppsAndShell && page.theming.enableTerminal

        SettingsOption {
            // search: чорний темний термінал dark mode terminal
            icon: "dark_mode"
            label: Translation.tr("Always dark")
            note: Translation.tr("Also when the system uses the light theme")
            value: page.terminal.forceDarkMode
            onEdited: newValue => {
                page.terminal.forceDarkMode = newValue;
                page.regenerate();
            }
        }
        SettingsSlider {
            // search: контраст яскравість тексту foreground boost contrast виразність
            icon: "format_color_text"
            label: Translation.tr("Text contrast")
            note: Translation.tr("At a higher value, the text is easier to see")
            stepSize: 5
            value: page.terminal.termFgBoost * 100
            onCommitted: newValue => {
                page.terminal.termFgBoost = newValue / 100;
                page.regenerate();
            }
        }
        SettingsSlider {
            // search: гармонія відтінок акцент harmony hue наближати blend
            icon: "invert_colors"
            label: Translation.tr("Mix with the wallpaper color")
            note: Translation.tr("At 0%, red, green and blue do not change")
            stepSize: 5
            value: page.terminal.harmony * 100
            onCommitted: newValue => {
                page.terminal.harmony = newValue / 100;
                page.regenerate();
            }
        }
        SettingsSlider {
            // search: гармонія поріг відтінок harmonize threshold hue зсув shift
            icon: "gradient"
            label: Translation.tr("Maximum hue change")
            note: Translation.tr("Keeps the colors easy to identify. For example, red does not become green.")
            shown: page.terminal.harmony > 0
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
            label: Translation.tr("Find system updates")
            note: Translation.tr("Shows the number of updates on the page “%1”. It does not install them.").arg(Translation.tr("About"))
            value: Config.options.updates.enableCheck
            onEdited: newValue => Config.options.updates.enableCheck = newValue
        }
        SettingsSlider {
            // search: інтервал оновлень частота updates interval кожні every
            icon: "update"
            label: Translation.tr("Time between checks")
            shown: Config.options.updates.enableCheck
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
            note: Translation.tr("The number of measurements in the processor and memory graphs. Now this is approximately %1 min.").arg(Math.max(1, Math.round(value * Config.options.resources.updateInterval / 60000)))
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
            note: Translation.tr("Hides icons that the app marks as not important")
            value: Config.options.tray.filterPassive
            onEdited: newValue => Config.options.tray.filterPassive = newValue
        }
        SettingsOption {
            // search: трей лоток ідентифікатор tray item id tooltip ідентифікатор identifiers
            icon: "tag"
            label: Translation.tr("Show icon names")
            note: Translation.tr("Shows the name from the settings file in the tooltip of an icon")
            value: Config.options.tray.showItemId
            onEdited: newValue => Config.options.tray.showItemId = newValue
        }
    }

    ContentSection {
        icon: "block"
        title: Translation.tr("Programs that conflict with the shell")

        SettingsOption {
            // search: конфлікт mako dunst сповіщення conflict killer notification daemon
            icon: "notifications_off"
            label: Translation.tr("Close other notification services")
            note: Translation.tr("mako and dunst take the notifications of the shell. When this is off, the shell asks you at startup.")
            value: Config.options.conflictKiller.autoKillNotificationDaemons
            onEdited: newValue => Config.options.conflictKiller.autoKillNotificationDaemons = newValue
        }
        SettingsOption {
            // search: конфлікт kded6 kde трей лоток conflict killer tray
            icon: "layers_clear"
            label: Translation.tr("Close the KDE service that takes the icons")
            note: Translation.tr("Because of kded6, app icons are not in the menu bar. When this is off, the shell asks you at startup.")
            value: Config.options.conflictKiller.autoKillTrays
            onEdited: newValue => Config.options.conflictKiller.autoKillTrays = newValue
        }
    }
}
