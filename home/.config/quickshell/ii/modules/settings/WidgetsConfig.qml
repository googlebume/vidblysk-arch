import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true

    readonly property var clock: Config.options.background.widgets.clock
    readonly property var digital: clock.digital
    readonly property var cookie: clock.cookie
    readonly property var weather: Config.options.bar.weather

    // The centered clock of the lock screen has a look of its own, see ClockWidget
    readonly property bool lockStyleUsed: !Config.options.lock.centerClock && !Config.options.lock.useHyprlock
    function styleUsed(name: string): bool {
        return clock.enable && ((!clock.showOnlyWhenLocked && clock.style === name) || (lockStyleUsed && clock.styleLocked === name));
    }
    readonly property bool digitalUsed: styleUsed("digital")
    readonly property bool cookieUsed: styleUsed("cookie")

    ContentSection {
        icon: "schedule"
        title: Translation.tr("Desktop clock")

        SettingsOption {
            // search: віджет робочий стіл desktop clock widget
            icon: "schedule"
            label: Translation.tr("Clock on the desktop")
            value: page.clock.enable
            onEdited: newValue => page.clock.enable = newValue
        }
        SettingsOption {
            // search: lock screen only
            enabled: page.clock.enable
            icon: "lock_clock"
            label: Translation.tr("Only on the lock screen")
            value: page.clock.showOnlyWhenLocked
            onEdited: newValue => page.clock.showOnlyWhenLocked = newValue
        }
        SettingsChoice {
            // search: стиль годинника digital cookie style
            enabled: page.clock.enable && !page.clock.showOnlyWhenLocked
            title: Translation.tr("Look")
            currentValue: page.clock.style
            onSelected: newValue => page.clock.style = newValue
            options: [
                { displayName: Translation.tr("Digital clock"), icon: "timer_10", value: "digital" },
                { displayName: Translation.tr("Clock with hands"), icon: "cookie", value: "cookie" }
            ]
        }
        SettingsChoice {
            // search: стиль заблокований lock screen clock style
            enabled: page.clock.enable && page.lockStyleUsed
            title: Translation.tr("Look on the lock screen")
            note: !page.clock.enable || page.lockStyleUsed ? ""
                : Config.options.lock.useHyprlock ? Translation.tr("The screen is locked by hyprlock now, which has its own clock")
                : Translation.tr("There is a large clock in the center now. You can turn it off on the page “%1”").arg(Translation.tr("Lock screen"))
            currentValue: page.clock.styleLocked
            onSelected: newValue => page.clock.styleLocked = newValue
            options: [
                { displayName: Translation.tr("Digital clock"), icon: "timer_10", value: "digital" },
                { displayName: Translation.tr("Clock with hands"), icon: "cookie", value: "cookie" }
            ]
        }
        SettingsChoice {
            // search: місце позиція перетягнути position placement drag
            enabled: page.clock.enable
            title: Translation.tr("Clock position")
            note: page.clock.placementStrategy === "free" ? Translation.tr("Drag the clock with the mouse to where you want it") : Translation.tr("The place is picked automatically from the wallpaper")
            currentValue: page.clock.placementStrategy
            onSelected: newValue => page.clock.placementStrategy = newValue
            options: [
                { displayName: Translation.tr("Free"), value: "free" },
                { displayName: Translation.tr("Calm area"), value: "leastBusy" },
                { displayName: Translation.tr("Busy area"), value: "mostBusy" }
            ]
        }
    }

    ContentSection {
        visible: page.digitalUsed
        icon: "timer_10"
        title: Translation.tr("Digital clock options")

        SettingsOption {
            // search: date
            icon: "date_range"
            label: Translation.tr("Show the date")
            value: page.digital.showDate
            onEdited: newValue => page.digital.showDate = newValue
        }
        SettingsOption {
            // search: вертикально стовпчик vertical
            icon: "vertical_distribute"
            label: Translation.tr("Minutes below hours")
            value: page.digital.vertical
            onEdited: newValue => page.digital.vertical = newValue
        }
        SettingsOption {
            // search: align вирівнювання
            enabled: !page.digital.vertical
            icon: "format_align_left"
            label: Translation.tr("Align by position on the screen")
            note: Translation.tr("Text aligns left on the left side of the screen and right on the right side")
            value: page.digital.adaptiveAlignment
            onEdited: newValue => page.digital.adaptiveAlignment = newValue
        }
        SettingsOption {
            // search: анімація animation
            icon: "animation"
            label: Translation.tr("Animate digits")
            value: page.digital.animateChange
            onEdited: newValue => page.digital.animateChange = newValue
        }
    }

    ContentSection {
        visible: page.digitalUsed
        icon: "text_format"
        title: Translation.tr("Digital clock font")

        SettingsField {
            // search: font family
            title: Translation.tr("Font")
            value: page.digital.font.family
            check: text => Qt.fontFamilies().includes(text) ? "" : Translation.tr("This font isn't installed")
            onEdited: newValue => page.digital.font.family = newValue
        }
        SettingsSlider {
            // search: font size
            icon: "format_size"
            label: Translation.tr("Size")
            from: 50
            to: 700
            format: v => `${Math.round(v)}`
            value: page.digital.font.size
            onEdited: newValue => page.digital.font.size = newValue
        }
        SettingsSlider {
            // search: жирність товщина font weight bold
            icon: "format_bold"
            label: Translation.tr("Weight")
            from: 1
            to: 1000
            format: v => `${Math.round(v)}`
            value: page.digital.font.weight
            onEdited: newValue => page.digital.font.weight = newValue
        }
        SettingsSlider {
            // search: font width
            icon: "fit_width"
            label: Translation.tr("Letter width")
            note: Translation.tr("Only works with fonts that support it, such as Google Sans Flex")
            from: 25
            to: 125
            value: page.digital.font.width
            onEdited: newValue => page.digital.font.width = newValue
        }
        SettingsSlider {
            // search: font roundness
            icon: "line_curve"
            label: Translation.tr("Letter roundness")
            note: Translation.tr("This also depends on the font")
            value: page.digital.font.roundness
            onEdited: newValue => page.digital.font.roundness = newValue
        }
    }

    ContentSection {
        visible: page.cookieUsed
        icon: "cookie"
        title: Translation.tr("Clock shape")

        SettingsNumber {
            // search: форма кути печиво sides cookie shape
            icon: "add_triangle"
            label: Translation.tr("Number of scallops")
            from: 0
            to: 40
            value: page.cookie.sides
            onEdited: newValue => page.cookie.sides = newValue
        }
        SettingsOption {
            // search: sine wave
            icon: "airwave"
            label: Translation.tr("Softer scallops")
            note: Translation.tr("The edge is more even with any number of them, but the shape changes less smoothly")
            value: page.cookie.useSineCookie
            onEdited: newValue => page.cookie.useSineCookie = newValue
        }
        SettingsOption {
            // search: rotate обертання
            enabled: !Appearance.reduceMotion
            icon: "autoplay"
            label: Translation.tr("Rotate constantly")
            note: enabled ? Translation.tr("Puts a heavy load on the graphics card and drains the battery faster") : Translation.tr("Off because “Reduce motion” is on")
            value: page.cookie.constantlyRotate
            onEdited: newValue => page.cookie.constantlyRotate = newValue
        }
        SettingsOption {
            // search: ai gemini штучний інтелект автоматично
            icon: "wand_stars"
            label: Translation.tr("Match the look to the wallpaper (Gemini)")
            note: Translation.tr("A smaller copy of the wallpaper is sent to Google. Needs a Gemini key, which you enter in the left sidebar")
            value: page.cookie.aiStyling
            onEdited: newValue => page.cookie.aiStyling = newValue
        }
    }

    ContentSection {
        visible: page.cookieUsed
        icon: "radio"
        title: Translation.tr("Dial and hands")

        SettingsChoice {
            // search: dial style numbers
            title: Translation.tr("Dial")
            currentValue: page.cookie.dialNumberStyle
            onSelected: newValue => {
                page.cookie.dialNumberStyle = newValue;
                if (newValue !== "dots" && newValue !== "full") page.cookie.hourMarks = false;
                if (newValue === "numbers") page.cookie.timeIndicators = false;
            }
            options: [
                { displayName: Translation.tr("None"), value: "none" },
                { displayName: Translation.tr("Dots"), value: "dots" },
                { displayName: Translation.tr("Lines"), value: "full" },
                { displayName: Translation.tr("Numbers"), value: "numbers" }
            ]
        }
        SettingsOption {
            // search: hour marks
            enabled: page.cookie.dialNumberStyle === "dots" || page.cookie.dialNumberStyle === "full"
            icon: "brightness_7"
            label: Translation.tr("Inner circle with hour marks")
            note: enabled ? "" : Translation.tr("Only with dots or lines on the dial")
            value: page.cookie.hourMarks
            onEdited: newValue => page.cookie.hourMarks = newValue
        }
        SettingsOption {
            // search: digits time
            enabled: page.cookie.dialNumberStyle !== "numbers"
            icon: "timer_10"
            label: Translation.tr("Time in digits in the middle")
            note: enabled ? "" : Translation.tr("Not available when the dial already has numbers")
            value: page.cookie.timeIndicators
            onEdited: newValue => page.cookie.timeIndicators = newValue
        }
        SettingsChoice {
            // search: hour hand
            title: Translation.tr("Hour hand")
            currentValue: page.cookie.hourHandStyle
            onSelected: newValue => page.cookie.hourHandStyle = newValue
            options: [
                { displayName: Translation.tr("None"), value: "hide" },
                { displayName: Translation.tr("Classic hand"), value: "classic" },
                { displayName: Translation.tr("Outline"), value: "hollow" },
                { displayName: Translation.tr("Solid"), value: "fill" }
            ]
        }
        SettingsChoice {
            // search: minute hand
            title: Translation.tr("Minute hand")
            currentValue: page.cookie.minuteHandStyle
            onSelected: newValue => page.cookie.minuteHandStyle = newValue
            options: [
                { displayName: Translation.tr("None"), value: "hide" },
                { displayName: Translation.tr("Classic hand"), value: "classic" },
                { displayName: Translation.tr("Thin"), value: "thin" },
                { displayName: Translation.tr("Medium"), value: "medium" },
                { displayName: Translation.tr("Thick"), value: "bold" }
            ]
        }
        SettingsChoice {
            // search: second hand
            enabled: Config.options.time.secondPrecision
            title: Translation.tr("Second hand")
            note: enabled ? "" : Translation.tr("Turn on seconds on the page “%1” first").arg(Translation.tr("Language & time"))
            currentValue: page.cookie.secondHandStyle
            onSelected: newValue => page.cookie.secondHandStyle = newValue
            options: [
                { displayName: Translation.tr("None"), value: "hide" },
                { displayName: Translation.tr("Classic hand"), value: "classic" },
                { displayName: Translation.tr("Line"), value: "line" },
                { displayName: Translation.tr("Dot"), value: "dot" }
            ]
        }
        SettingsChoice {
            // search: date style
            title: Translation.tr("Date")
            currentValue: page.cookie.dateStyle
            onSelected: newValue => page.cookie.dateStyle = newValue
            options: [
                { displayName: Translation.tr("None"), value: "hide" },
                { displayName: Translation.tr("Bubbles"), value: "bubble" },
                { displayName: Translation.tr("Along the edge"), value: "border" },
                { displayName: Translation.tr("Rectangle"), value: "rect" }
            ]
        }
    }

    ContentSection {
        icon: "format_quote"
        title: Translation.tr("Quote")

        SettingsOption {
            // search: текст напис quote
            enabled: page.clock.enable
            icon: "format_quote"
            label: Translation.tr("Show a quote below the clock")
            note: enabled ? "" : Translation.tr("Turn on the clock first")
            value: page.clock.quote.enable
            onEdited: newValue => page.clock.quote.enable = newValue
        }
        SettingsField {
            // search: quote text
            enabled: page.clock.enable && page.clock.quote.enable
            wide: true
            title: Translation.tr("Quote text")
            prompt: Translation.tr("Any text")
            value: page.clock.quote.text
            onEdited: newValue => page.clock.quote.text = newValue
        }
    }

    ContentSection {
        icon: "weather_mix"
        title: Translation.tr("Weather")

        SettingsOption {
            // search: віджет погоди weather widget
            icon: "weather_mix"
            label: Translation.tr("Weather on the desktop")
            value: Config.options.background.widgets.weather.enable
            onEdited: newValue => Config.options.background.widgets.weather.enable = newValue
        }
        SettingsChoice {
            // search: місце позиція position placement
            enabled: Config.options.background.widgets.weather.enable
            title: Translation.tr("Weather position")
            currentValue: Config.options.background.widgets.weather.placementStrategy
            onSelected: newValue => Config.options.background.widgets.weather.placementStrategy = newValue
            options: [
                { displayName: Translation.tr("Free"), value: "free" },
                { displayName: Translation.tr("Calm area"), value: "leastBusy" },
                { displayName: Translation.tr("Busy area"), value: "mostBusy" }
            ]
        }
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
            // Weather.qml puts the name into a shell command as it is
            check: text => /[^\w .,+\-\u00C0-\u024F\u0400-\u04FF]/.test(text) ? Translation.tr("Only letters, digits, spaces, commas and hyphens") : ""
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
