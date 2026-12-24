pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

ContentPage {
    id: page
    forceWidth: true

    readonly property var desktop: Config.options.background.desktop
    readonly property var clock: Config.options.background.widgets.clock
    readonly property var cookie: clock.cookie
    readonly property var weather: Config.options.bar.weather

    readonly property string face: DesktopWidgets.known[shown]?.type === "clock" ? DesktopWidgets.valuesOf(DesktopWidgets.known[shown]).face : ""
    readonly property bool digitalUsed: face === "plain"
    readonly property bool cookieUsed: face === "cookie"

    readonly property string shown: list.chosen
    onRevealing: name => { // A row of the clock found by the search
        const has = item => Array.from(item.children).some(child => child.label === name || child.title === name || has(child));
        if (has(digitalPart) || has(cookiePart)) {
            const right = values => (values.face === "cookie") === has(cookiePart) && ["cookie", "plain"].includes(values.face);
            list.wanted = list.placed.find(entry => entry.type === "clock" && right(DesktopWidgets.valuesOf(entry)))?.id ?? list.wanted;
        }
    }

    ContentSection {
        icon: "widgets"
        title: Translation.tr("Desktop widgets")

        SettingsLink {
            // search: додати віджет галерея розставити add widget gallery edit
            icon: "dashboard_customize"
            label: Translation.tr("Add and arrange widgets")
            note: Translation.tr("Opens an empty workspace with the gallery of widgets")
            onClicked: Quickshell.execDetached(["qs", "-p", Quickshell.shellPath("shell.qml"), "ipc", "call", "desktopEdit", "open"])
        }
        SettingsOption {
            // search: сховати віджети hide
            icon: "visibility_off"
            label: Translation.tr("Hide all widgets")
            note: Translation.tr("Their places and options are kept")
            value: page.desktop.hidden
            onEdited: newValue => page.desktop.hidden = newValue
        }
    }

    WidgetsLook { board: DesktopWidgets }
    WidgetsPlaced { id: list; board: DesktopWidgets }

    Loader {
        Layout.fillWidth: true
        active: page.shown !== ""
        visible: active
        sourceComponent: WidgetSection { board: DesktopWidgets; itemId: page.shown }
    }

    ClockDigits {
        id: digitalPart
        visible: page.digitalUsed
        options: page.clock.digital
    }
    ClockHands {
        id: cookiePart
        visible: page.cookieUsed
        options: page.cookie
    }
    ClockQuote {
        shown: page.digitalUsed
        options: page.clock.quote
    }

    ContentSection {
        icon: "weather_mix"
        title: Translation.tr("Weather")

        SettingsLink {
            // search: weather bar
            icon: "toolbar"
            label: Translation.tr("Weather in the menu bar")
            page: "menubar"
            target: Translation.tr("Weather")
        }
    }

    ContentSection {
        icon: "location_on"
        title: Translation.tr("Weather data")

        SettingsOption {
            // search: геолокація координати gps location
            icon: "my_location"
            service: true
            label: Translation.tr("Detect location automatically")
            note: Translation.tr("Takes effect after the shell restarts")
            value: page.weather.enableGPS
            onEdited: newValue => page.weather.enableGPS = newValue
        }
        SettingsField {
            // search: населений пункт city
            title: Translation.tr("City")
            hint: page.weather.enableGPS ? Translation.tr("Used when your location can't be detected. If empty, it is looked up by IP address") : Translation.tr("If empty, your location is looked up by IP address")
            value: page.weather.city
            onEdited: newValue => page.weather.city = newValue.trim()
        }
        SettingsChoice {
            // search: фаренгейт цельсій fahrenheit celsius units
            title: Translation.tr("Units")
            currentValue: page.weather.useUSCS
            onSelected: newValue => page.weather.useUSCS = newValue
            options: [
                { displayName: Translation.tr("°C, km/h"), value: false },
                { displayName: Translation.tr("°F, mph"), value: true }
            ]
        }
        SettingsSlider {
            // search: інтервал refresh interval
            icon: "update"
            label: Translation.tr("Update every")
            from: 5
            to: 60
            stepSize: 5
            format: v => Translation.tr("%1 min").arg(Math.round(v))
            value: page.weather.fetchInterval
            onCommitted: newValue => page.weather.fetchInterval = newValue
        }
    }
}
