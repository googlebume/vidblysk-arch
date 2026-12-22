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

    ContentSection {
        icon: "toolbar"
        title: "Вигляд"

        SettingsChoice {
            enabled: !page.vertical && !page.apple.increaseContrast
            title: "Прозорість тла"
            note: page.vertical ? "Діє, коли смуга вгорі або внизу екрана"
                : page.apple.increaseContrast ? "З підвищеним контрастом завжди матове скло"
                : page.apple.menuBarStyle === "clear" ? "Колір тексту сам підлаштовується під шпалери" : ""
            currentValue: page.apple.menuBarStyle
            onSelected: newValue => page.apple.menuBarStyle = newValue
            options: [
                { displayName: "Матове скло", value: "glass" },
                { displayName: "Легке", value: "tinted" },
                { displayName: "Прозоре", value: "clear" }
            ]
        }
        SettingsChoice {
            visible: page.vertical
            title: "Форма"
            currentValue: page.bar.cornerStyle
            onSelected: newValue => page.bar.cornerStyle = newValue
            options: [
                { displayName: "Заокруглений стик", value: 0 },
                { displayName: "Плаваюча", value: 1 },
                { displayName: "Прямокутна", value: 2 }
            ]
        }
        SettingsChoice {
            visible: page.vertical
            title: "Групи елементів"
            currentValue: page.bar.borderless
            onSelected: newValue => page.bar.borderless = newValue
            options: [
                { displayName: "На підкладках", value: false },
                { displayName: "Розділені лініями", value: true }
            ]
        }
    }

    ContentSection {
        icon: "spoke"
        title: "Розташування"

        SettingsChoice {
            title: "Край екрана"
            currentValue: (page.bar.bottom ? 1 : 0) | (page.bar.vertical ? 2 : 0)
            onSelected: newValue => {
                page.bar.bottom = (newValue & 1) !== 0;
                page.bar.vertical = (newValue & 2) !== 0;
            }
            options: [
                { displayName: "Верхній", value: 0 },
                { displayName: "Нижній", value: 1 },
                { displayName: "Лівий", value: 2 },
                { displayName: "Правий", value: 3 }
            ]
        }
        SettingsOption {
            icon: "visibility_off"
            label: "Автоматично ховати"
            value: page.bar.autoHide.enable
            onEdited: newValue => page.bar.autoHide.enable = newValue
        }
    }

    ContentSection {
        icon: "widgets"
        title: "Елементи"

        SettingsOption {
            visible: !page.vertical
            icon: "monitoring"
            label: "Моніторинг системи"
            note: "Кнопка з графіками навантаження та списком процесів"
            value: page.apple.menuBarMonitor
            onEdited: newValue => page.apple.menuBarMonitor = newValue
        }
        SettingsOption {
            visible: !page.vertical
            icon: "memory"
            label: "Пам'ять і процесор"
            note: "Якщо вимкнено, показник з'являється лише за надмірного навантаження"
            value: page.apple.menuBarResources
            onEdited: newValue => page.apple.menuBarResources = newValue
        }
        SettingsOption {
            visible: !page.vertical
            icon: "cloud"
            label: "Погода"
            note: `Місто й одиниці вимірювання: сторінка «${Translation.tr("Services")}»`
            value: page.bar.weather.enable
            onEdited: newValue => page.bar.weather.enable = newValue
        }
        SettingsOption {
            visible: page.vertical
            icon: "counter_2"
            label: "Кількість непрочитаних сповіщень"
            note: "Якщо вимкнено, про нові сповіщення нагадує лише крапка"
            value: page.bar.indicators.notifications.showUnreadCount
            onEdited: newValue => page.bar.indicators.notifications.showUnreadCount = newValue
        }
        SettingsOption {
            icon: "ads_click"
            label: "Показувати подробиці після натискання"
            note: "Якщо вимкнено, вони з'являються, щойно навести курсор"
            value: page.bar.tooltips.clickToShow
            onEdited: newValue => page.bar.tooltips.clickToShow = newValue
        }
    }

    ContentSection {
        icon: "apps"
        title: "Значки програм"

        SettingsOption {
            visible: !page.vertical
            icon: "apps"
            label: "Показувати на смузі"
            note: "Якщо вимкнено, вони сховані за стрілкою"
            value: page.apple.menuBarTray
            onEdited: newValue => page.apple.menuBarTray = newValue
        }
        SettingsOption {
            icon: "keep"
            label: "Закріплювати нові значки"
            note: page.vertical ? "Незакріплені сховані за стрілкою" : "Закріплені стоять першими"
            value: Config.options.tray.invertPinnedItems
            onEdited: newValue => Config.options.tray.invertPinnedItems = newValue
        }
        SettingsOption {
            icon: "colors"
            label: "Приглушити кольори значків"
            value: Config.options.tray.monochromeIcons
            onEdited: newValue => Config.options.tray.monochromeIcons = newValue
        }
    }

    ContentSection {
        id: tools
        visible: !page.vertical
        icon: "build"
        title: "Інструменти"

        SettingsOption {
            icon: "build"
            label: "Показувати інструменти"
            note: "Якщо вимкнено, більшість із них є в правій панелі"
            value: page.apple.menuBarTools
            onEdited: newValue => page.apple.menuBarTools = newValue
        }
        Repeater {
            model: [
                { key: "showScreenSnip", icon: "content_cut", label: "Скріншот" },
                { key: "showScreenRecord", icon: "videocam", label: "Запис екрана" },
                { key: "showColorPicker", icon: "colorize", label: "Піпетка" },
                { key: "showKeyboardToggle", icon: "keyboard", label: "Екранна клавіатура" },
                { key: "showMicToggle", icon: "mic", label: "Мікрофон" },
                { key: "showDarkModeToggle", icon: "dark_mode", label: "Світла або темна тема" },
                { key: "showPerformanceProfileToggle", icon: "speed", label: "Профіль продуктивності" }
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
        title: "Робочі столи"

        SettingsOption {
            icon: "award_star"
            label: "Значки відкритих програм"
            value: page.bar.workspaces.showAppIcons
            onEdited: newValue => page.bar.workspaces.showAppIcons = newValue
        }
        SettingsOption {
            visible: page.vertical
            enabled: page.bar.workspaces.showAppIcons
            icon: "colors"
            label: "Приглушити кольори значків"
            value: page.bar.workspaces.monochromeIcons
            onEdited: newValue => page.bar.workspaces.monochromeIcons = newValue
        }
        SettingsOption {
            icon: "counter_1"
            label: "Завжди показувати номери"
            note: "Якщо вимкнено, вони з'являються, поки натиснуто Super"
            value: page.bar.workspaces.alwaysShowNumbers
            onEdited: newValue => page.bar.workspaces.alwaysShowNumbers = newValue
        }
        SettingsChoice {
            title: "Вигляд номерів"
            currentValue: {
                const map = page.bar.workspaces.numberMap;
                return map.every((name, i) => name === `${i + 1}`) ? '[]' : JSON.stringify(map);
            }
            onSelected: newValue => page.bar.workspaces.numberMap = JSON.parse(newValue)
            options: [
                { displayName: "Звичайні", value: '[]' },
                { displayName: "Ієрогліфи", value: '["一","二","三","四","五","六","七","八","九","十","十一","十二","十三","十四","十五","十六","十七","十八","十九","二十"]' },
                { displayName: "Римські", value: '["I","II","III","IV","V","VI","VII","VIII","IX","X","XI","XII","XIII","XIV","XV","XVI","XVII","XVIII","XIX","XX"]' }
            ]
        }
        ConfigSpinBox {
            icon: "view_column"
            text: "Кількість робочих столів"
            value: Config.options.bar.workspaces.shown
            from: 1
            to: 30
            stepSize: 1
            onValueChanged: {
                Config.options.bar.workspaces.shown = value;
            }
        }
    }
}
