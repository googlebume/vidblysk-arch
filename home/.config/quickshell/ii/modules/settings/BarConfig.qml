import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// The bar at the top or bottom and the one at a side have different contents. Only what the current one uses is shown.
ContentPage {
    id: page
    forceWidth: true

    readonly property var apple: Config.options.appearance.apple
    readonly property var bar: Config.options.bar
    readonly property bool vertical: bar.vertical
    readonly property var openOptions: [
        { displayName: Translation.tr("On pointing"), value: "hover" },
        { displayName: Translation.tr("On click"), value: "click" }
    ]

    ContentSection {
        icon: "toolbar"
        title: Translation.tr("Appearance")

        SettingsChoice {
            enabled: !page.vertical && !page.apple.increaseContrast
            // search: скло матове прозора бар
            title: Translation.tr("Background transparency")
            note: page.vertical ? Translation.tr("This works when the bar is at the top or bottom of the screen")
                : page.apple.increaseContrast ? Translation.tr("When the contrast is increased, the glass is always frosted")
                : page.apple.menuBarStyle === "clear" ? Translation.tr("The text color changes with the wallpaper automatically")
                : page.apple.menuBarStyle === "glass" ? Translation.tr("Set the exact level on the page “%1”").arg(Translation.tr("Transparency")) : ""
            currentValue: page.apple.menuBarStyle
            onSelected: newValue => page.apple.menuBarStyle = newValue
            options: [
                { displayName: Translation.tr("Frosted glass"), value: "glass" },
                { displayName: Translation.tr("Light tint"), value: "tinted" },
                { displayName: Translation.tr("Transparent"), value: "clear" }
            ]
        }
        SettingsChoice {
            shown: page.vertical
            title: Translation.tr("Shape")
            currentValue: page.bar.cornerStyle
            onSelected: newValue => page.bar.cornerStyle = newValue
            options: [
                { displayName: Translation.tr("Joined to the edge"), value: 0 },
                { displayName: Translation.tr("Floating"), value: 1 },
                { displayName: Translation.tr("Rectangular"), value: 2 }
            ]
        }
        SettingsChoice {
            shown: page.vertical
            title: Translation.tr("Groups of items")
            currentValue: page.bar.borderless
            onSelected: newValue => page.bar.borderless = newValue
            options: [
                { displayName: Translation.tr("On a background"), value: false },
                { displayName: Translation.tr("Divided by lines"), value: true }
            ]
        }
    }

    ContentSection {
        icon: "spoke"
        title: Translation.tr("Position")

        SettingsChoice {
            title: Translation.tr("Screen edge")
            currentValue: (page.bar.bottom ? 1 : 0) | (page.bar.vertical ? 2 : 0)
            onSelected: newValue => {
                page.bar.bottom = (newValue & 1) !== 0;
                page.bar.vertical = (newValue & 2) !== 0;
            }
            options: [
                { displayName: Translation.tr("Top"), value: 0 },
                { displayName: Translation.tr("Bottom"), value: 1 },
                { displayName: Translation.tr("Left"), value: 2 },
                { displayName: Translation.tr("Right"), value: 3 }
            ]
        }
        SettingsOption {
            icon: "visibility_off"
            label: Translation.tr("Hide automatically")
            value: page.bar.autoHide.enable
            onEdited: newValue => page.bar.autoHide.enable = newValue
        }
    }

    ContentSection {
        icon: "widgets"
        title: Translation.tr("Elements")

        SettingsOption {
            // search: плеєр програвач музика трек media music
            icon: "music_note"
            label: Translation.tr("Player")
            note: Translation.tr("The name of the track that plays now")
            value: page.apple.menuBarPlayer
            onEdited: newValue => page.apple.menuBarPlayer = newValue
        }
        SettingsOption {
            shown: !page.vertical
            icon: "monitoring"
            label: Translation.tr("System monitor")
            note: Translation.tr("A button with load graphs and a list of processes")
            value: page.apple.menuBarMonitor
            onEdited: newValue => page.apple.menuBarMonitor = newValue
        }
        SettingsOption {
            shown: !page.vertical
            icon: "memory"
            label: Translation.tr("Memory and processor")
            note: Translation.tr("When this is off, a value appears only at a high load")
            value: page.apple.menuBarResources
            onEdited: newValue => page.apple.menuBarResources = newValue
        }
        SettingsOption {
            shown: !page.vertical
            icon: "cloud"
            label: Translation.tr("Weather")
            note: Translation.tr("Change the city and units on the page “%1”").arg(Translation.tr("Widgets"))
            value: page.bar.weather.enable
            onEdited: newValue => page.bar.weather.enable = newValue
        }
        SettingsOption {
            shown: page.vertical
            icon: "counter_2"
            label: Translation.tr("Number of unread notifications")
            note: Translation.tr("When this is off, a dot shows that there are new notifications")
            value: page.bar.indicators.notifications.showUnreadCount
            onEdited: newValue => page.bar.indicators.notifications.showUnreadCount = newValue
        }
        SettingsOption {
            icon: "ads_click"
            label: Translation.tr("Show details on click")
            note: Translation.tr("When this is off, details appear when you point at an item")
            value: page.bar.tooltips.clickToShow
            onEdited: newValue => page.bar.tooltips.clickToShow = newValue
        }
    }

    ContentSection {
        icon: "left_click"
        title: Translation.tr("How to open panels")

        SettingsChoice {
            shown: !page.vertical && page.apple.menuBarPlayer
            // search: плеєр музика наведення клік hover click media music
            title: Translation.tr("Player")
            note: page.bar.openOn.player === "hover" ? Translation.tr("The player closes when the pointer moves away. Click the item to keep it open.") : ""
            currentValue: page.bar.openOn.player
            onSelected: newValue => page.bar.openOn.player = newValue
            options: page.openOptions
        }
        SettingsChoice {
            shown: !page.vertical && page.apple.menuBarMonitor
            // search: монітор навантаження диспетчер завдань наведення клік hover click task manager
            title: Translation.tr("System monitor")
            note: page.bar.openOn.monitor === "hover" ? Translation.tr("Click to open the task manager") : Translation.tr("Right-click to open the small window. Click to open the task manager.")
            currentValue: page.bar.openOn.monitor
            onSelected: newValue => page.bar.openOn.monitor = newValue
            options: page.openOptions
        }
        SettingsChoice {
            // search: ліва панель наведення клік hover click sidebar
            title: Translation.tr("Left sidebar")
            note: page.bar.openOn.leftSidebar === "hover" ? Translation.tr("The panel closes when the pointer moves away. Click the button or the panel to keep it open.") : ""
            currentValue: page.bar.openOn.leftSidebar
            onSelected: newValue => page.bar.openOn.leftSidebar = newValue
            options: page.openOptions
        }
        SettingsChoice {
            // search: права панель центр керування наведення клік hover click sidebar control center
            title: Translation.tr("Right sidebar")
            note: page.bar.openOn.rightSidebar === "hover" ? Translation.tr("The panel closes when the pointer moves away. Click the button or the panel to keep it open.") : ""
            currentValue: page.bar.openOn.rightSidebar
            onSelected: newValue => page.bar.openOn.rightSidebar = newValue
            options: page.openOptions
        }
    }

    ContentSection {
        icon: "apps"
        title: Translation.tr("App icons")

        SettingsOption {
            shown: !page.vertical
            icon: "apps"
            label: Translation.tr("Show in the menu bar")
            note: Translation.tr("When this is off, an arrow hides them")
            value: page.apple.menuBarTray
            onEdited: newValue => page.apple.menuBarTray = newValue
        }
        SettingsOption {
            icon: "keep"
            label: Translation.tr("Pin new icons")
            note: page.vertical ? Translation.tr("An arrow hides icons that are not pinned") : Translation.tr("Pinned icons are first")
            value: Config.options.tray.invertPinnedItems
            onEdited: newValue => Config.options.tray.invertPinnedItems = newValue
        }
        SettingsOption {
            icon: "colors"
            label: Translation.tr("Make icon colors less bright")
            value: Config.options.tray.monochromeIcons
            onEdited: newValue => Config.options.tray.monochromeIcons = newValue
        }
    }

    ContentSection {
        id: tools
        shown: !page.vertical
        icon: "build"
        title: Translation.tr("Tools")

        SettingsOption {
            icon: "build"
            label: Translation.tr("Show tools")
            note: Translation.tr("When this is off, most tools are in the right sidebar")
            value: page.apple.menuBarTools
            onEdited: newValue => page.apple.menuBarTools = newValue
        }
        Repeater {
            model: [
                { key: "showScreenSnip", icon: "content_cut", label: Translation.tr("Screenshot") },
                { key: "showScreenRecord", icon: "videocam", label: Translation.tr("Screen recording") },
                { key: "showColorPicker", icon: "colorize", label: Translation.tr("Color picker") },
                { key: "showKeyboardToggle", icon: "keyboard", label: Translation.tr("On-screen keyboard") },
                { key: "showMicToggle", icon: "mic", label: Translation.tr("Microphone") },
                { key: "showDarkModeToggle", icon: "dark_mode", label: Translation.tr("Light or dark theme") },
                { key: "showPerformanceProfileToggle", icon: "speed", label: Translation.tr("Power mode") }
            ]
            SettingsOption {
                required property var modelData
                shown: page.apple.menuBarTools
                icon: modelData.icon
                label: modelData.label
                value: page.bar.utilButtons[modelData.key]
                onEdited: newValue => page.bar.utilButtons[modelData.key] = newValue
            }
        }
    }

    ContentSection {
        icon: "workspaces"
        title: Translation.tr("Workspaces in the menu bar")

        SettingsOption {
            icon: "award_star"
            label: Translation.tr("Icons of open apps")
            value: page.bar.workspaces.showAppIcons
            onEdited: newValue => page.bar.workspaces.showAppIcons = newValue
        }
        SettingsOption {
            shown: page.vertical && page.bar.workspaces.showAppIcons
            icon: "colors"
            label: Translation.tr("Make icon colors less bright")
            value: page.bar.workspaces.monochromeIcons
            onEdited: newValue => page.bar.workspaces.monochromeIcons = newValue
        }
        SettingsOption {
            icon: "counter_1"
            label: Translation.tr("Always show numbers")
            note: Translation.tr("When this is off, the numbers appear while you hold Super")
            value: page.bar.workspaces.alwaysShowNumbers
            onEdited: newValue => page.bar.workspaces.alwaysShowNumbers = newValue
        }
        SettingsChoice {
            // search: вигляд номерів столи
            title: Translation.tr("Style of numbers")
            currentValue: {
                const map = page.bar.workspaces.numberMap;
                return map.every((name, i) => name === `${i + 1}`) ? '[]' : JSON.stringify(map);
            }
            onSelected: newValue => page.bar.workspaces.numberMap = JSON.parse(newValue)
            options: [
                { displayName: Translation.tr("Arabic"), value: '[]' },
                { displayName: Translation.tr("Chinese"), value: '["一","二","三","四","五","六","七","八","九","十","十一","十二","十三","十四","十五","十六","十七","十八","十九","二十"]' },
                { displayName: Translation.tr("Roman"), value: '["I","II","III","IV","V","VI","VII","VIII","IX","X","XI","XII","XIII","XIV","XV","XVI","XVII","XVIII","XIX","XX"]' }
            ]
        }
        SettingsNumber {
            icon: "view_column"
            // search: столи столів
            label: Translation.tr("Number of workspaces")
            value: page.bar.workspaces.shown
            from: 1
            to: 30
            onEdited: newValue => page.bar.workspaces.shown = newValue
        }
    }
}
