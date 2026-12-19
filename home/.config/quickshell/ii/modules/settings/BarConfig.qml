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
        { displayName: Translation.tr("On hover"), value: "hover" },
        { displayName: Translation.tr("On click"), value: "click" }
    ]

    ContentSection {
        icon: "toolbar"
        title: Translation.tr("Appearance")

        SettingsChoice {
            enabled: !page.vertical && !page.apple.increaseContrast
            // search: скло матове прозора бар
            title: Translation.tr("Background transparency")
            note: page.vertical ? Translation.tr("Works when the bar is at the top or bottom of the screen")
                : page.apple.increaseContrast ? Translation.tr("With increased contrast, always frosted glass")
                : page.apple.menuBarStyle === "clear" ? Translation.tr("Text color adapts to the wallpaper by itself")
                : page.apple.menuBarStyle === "glass" ? Translation.tr("Exact level: page “%1”").arg(Translation.tr("Transparency")) : ""
            currentValue: page.apple.menuBarStyle
            onSelected: newValue => page.apple.menuBarStyle = newValue
            options: [
                { displayName: Translation.tr("Frosted glass"), value: "glass" },
                { displayName: Translation.tr("Light tint"), value: "tinted" },
                { displayName: Translation.tr("Transparent"), value: "clear" }
            ]
        }
        SettingsChoice {
            visible: page.vertical
            title: Translation.tr("Shape")
            currentValue: page.bar.cornerStyle
            onSelected: newValue => page.bar.cornerStyle = newValue
            options: [
                { displayName: Translation.tr("Rounded join"), value: 0 },
                { displayName: Translation.tr("Floating"), value: 1 },
                { displayName: Translation.tr("Rectangular"), value: 2 }
            ]
        }
        SettingsChoice {
            visible: page.vertical
            title: Translation.tr("Item groups")
            currentValue: page.bar.borderless
            onSelected: newValue => page.bar.borderless = newValue
            options: [
                { displayName: Translation.tr("On backgrounds"), value: false },
                { displayName: Translation.tr("Separated by lines"), value: true }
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
            visible: !page.vertical
            icon: "monitoring"
            label: Translation.tr("System monitor")
            note: Translation.tr("A button with load graphs and a process list")
            value: page.apple.menuBarMonitor
            onEdited: newValue => page.apple.menuBarMonitor = newValue
        }
        SettingsOption {
            visible: !page.vertical
            icon: "memory"
            label: Translation.tr("Memory and processor")
            note: Translation.tr("When off, a value appears only under heavy load")
            value: page.apple.menuBarResources
            onEdited: newValue => page.apple.menuBarResources = newValue
        }
        SettingsOption {
            visible: !page.vertical
            icon: "cloud"
            label: Translation.tr("Weather")
            note: Translation.tr("City and units can be changed on the page “%1”").arg(Translation.tr("Widgets"))
            value: page.bar.weather.enable
            onEdited: newValue => page.bar.weather.enable = newValue
        }
        SettingsOption {
            visible: page.vertical
            icon: "counter_2"
            label: Translation.tr("Unread notification count")
            note: Translation.tr("When off, only a dot marks new notifications")
            value: page.bar.indicators.notifications.showUnreadCount
            onEdited: newValue => page.bar.indicators.notifications.showUnreadCount = newValue
        }
        SettingsOption {
            icon: "ads_click"
            label: Translation.tr("Show details on click")
            note: Translation.tr("When off, they appear as soon as you point at an item")
            value: page.bar.tooltips.clickToShow
            onEdited: newValue => page.bar.tooltips.clickToShow = newValue
        }
    }

    ContentSection {
        icon: "left_click"
        title: Translation.tr("How panels open")

        SettingsChoice {
            visible: !page.vertical
            // search: плеєр музика наведення клік hover click media music
            title: Translation.tr("Player")
            note: page.bar.openOn.player === "hover" ? Translation.tr("Closes when the pointer leaves. A click on the item keeps it open") : ""
            currentValue: page.bar.openOn.player
            onSelected: newValue => page.bar.openOn.player = newValue
            options: page.openOptions
        }
        SettingsChoice {
            visible: !page.vertical
            enabled: page.apple.menuBarMonitor
            // search: монітор навантаження диспетчер завдань наведення клік hover click task manager
            title: Translation.tr("System monitor")
            note: page.bar.openOn.monitor === "hover" ? Translation.tr("A click opens the task manager") : Translation.tr("A middle click opens the task manager")
            currentValue: page.bar.openOn.monitor
            onSelected: newValue => page.bar.openOn.monitor = newValue
            options: page.openOptions
        }
        SettingsChoice {
            // search: ліва панель наведення клік hover click sidebar
            title: Translation.tr("Left sidebar")
            note: page.bar.openOn.leftSidebar === "hover" ? Translation.tr("Closes when the pointer leaves. A click on the button or inside keeps it open") : ""
            currentValue: page.bar.openOn.leftSidebar
            onSelected: newValue => page.bar.openOn.leftSidebar = newValue
            options: page.openOptions
        }
        SettingsChoice {
            // search: права панель центр керування наведення клік hover click sidebar control center
            title: Translation.tr("Right sidebar")
            note: page.bar.openOn.rightSidebar === "hover" ? Translation.tr("Closes when the pointer leaves. A click on the button or inside keeps it open") : ""
            currentValue: page.bar.openOn.rightSidebar
            onSelected: newValue => page.bar.openOn.rightSidebar = newValue
            options: page.openOptions
        }
    }

    ContentSection {
        icon: "apps"
        title: Translation.tr("App icons")

        SettingsOption {
            visible: !page.vertical
            icon: "apps"
            label: Translation.tr("Show in the menu bar")
            note: Translation.tr("When off, they are hidden behind the arrow")
            value: page.apple.menuBarTray
            onEdited: newValue => page.apple.menuBarTray = newValue
        }
        SettingsOption {
            icon: "keep"
            label: Translation.tr("Pin new icons")
            note: page.vertical ? Translation.tr("Unpinned ones are hidden behind the arrow") : Translation.tr("Pinned ones come first")
            value: Config.options.tray.invertPinnedItems
            onEdited: newValue => Config.options.tray.invertPinnedItems = newValue
        }
        SettingsOption {
            icon: "colors"
            label: Translation.tr("Mute icon colors")
            value: Config.options.tray.monochromeIcons
            onEdited: newValue => Config.options.tray.monochromeIcons = newValue
        }
    }

    ContentSection {
        id: tools
        visible: !page.vertical
        icon: "build"
        title: Translation.tr("Tools")

        SettingsOption {
            icon: "build"
            label: Translation.tr("Show tools")
            note: Translation.tr("When off, most of them are in the right sidebar")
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
                { key: "showPerformanceProfileToggle", icon: "speed", label: Translation.tr("Performance profile") }
            ]
            SettingsOption {
                required property var modelData
                enabled: page.apple.menuBarTools
                icon: modelData.icon
                label: modelData.label
                value: page.bar.utilButtons[modelData.key]
                onEdited: newValue => page.bar.utilButtons[modelData.key] = newValue
            }
        }
    }

    ContentSection {
        icon: "workspaces"
        title: Translation.tr("Workspaces in the bar")

        SettingsOption {
            icon: "award_star"
            label: Translation.tr("Icons of open apps")
            value: page.bar.workspaces.showAppIcons
            onEdited: newValue => page.bar.workspaces.showAppIcons = newValue
        }
        SettingsOption {
            visible: page.vertical
            enabled: page.bar.workspaces.showAppIcons
            icon: "colors"
            label: Translation.tr("Mute icon colors")
            value: page.bar.workspaces.monochromeIcons
            onEdited: newValue => page.bar.workspaces.monochromeIcons = newValue
        }
        SettingsOption {
            icon: "counter_1"
            label: Translation.tr("Always show numbers")
            note: Translation.tr("When off, they appear while Super is held")
            value: page.bar.workspaces.alwaysShowNumbers
            onEdited: newValue => page.bar.workspaces.alwaysShowNumbers = newValue
        }
        SettingsChoice {
            title: Translation.tr("Number style")
            currentValue: {
                const map = page.bar.workspaces.numberMap;
                return map.every((name, i) => name === `${i + 1}`) ? '[]' : JSON.stringify(map);
            }
            onSelected: newValue => page.bar.workspaces.numberMap = JSON.parse(newValue)
            options: [
                { displayName: Translation.tr("Plain"), value: '[]' },
                { displayName: Translation.tr("Chinese numerals"), value: '["一","二","三","四","五","六","七","八","九","十","十一","十二","十三","十四","十五","十六","十七","十八","十九","二十"]' },
                { displayName: Translation.tr("Roman"), value: '["I","II","III","IV","V","VI","VII","VIII","IX","X","XI","XII","XIII","XIV","XV","XVI","XVII","XVIII","XIX","XX"]' }
            ]
        }
        SettingsNumber {
            icon: "view_column"
            label: Translation.tr("Number of workspaces")
            value: page.bar.workspaces.shown
            from: 1
            to: 30
            onEdited: newValue => page.bar.workspaces.shown = newValue
        }
    }
}
