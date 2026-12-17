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
    readonly property var digital: clock.digital
    readonly property var cookie: clock.cookie
    readonly property var weather: Config.options.bar.weather

    // The centered clock of the lock screen has a look of its own, see ClockWidget
    readonly property bool lockStyleUsed: !Config.options.lock.centerClock
    readonly property string face: shown === "clock" ? (clock.enable && lockStyleUsed ? clock.styleLocked : "") : DesktopWidgets.known[shown]?.type === "clock" ? DesktopWidgets.valuesOf(DesktopWidgets.known[shown]).face : ""
    readonly property bool digitalUsed: face === "digital" || face === "plain"
    readonly property bool cookieUsed: face === "cookie"

    // Whose options are below: "clock", or the id of a widget
    property string wanted: "clock"
    readonly property var placed: Object.values(DesktopWidgets.known)
    readonly property string shown: placed.some(entry => entry.id === wanted) ? wanted : "clock"
    readonly property var general: DesktopWidgets.lookOf({ options: { style: desktop.style } })
    readonly property string plain: Theme.increaseContrast || Theme.reduceTransparency ? Translation.tr("The widgets are opaque while the contrast is increased or the transparency is off") : ""
    onRevealing: name => { // A row of the clock found by the search
        const has = item => Array.from(item.children).some(child => child.label === name || child.title === name || has(child));
        if (has(clockPart)) wanted = "clock";
        else if (has(digitalPart) || has(cookiePart)) {
            const right = values => (values.face === "cookie") === has(cookiePart) && ["cookie", "plain"].includes(values.face);
            wanted = placed.find(entry => entry.type === "clock" && right(DesktopWidgets.valuesOf(entry)))?.id ?? wanted;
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

    ContentSection {
        icon: "blur_on"
        title: Translation.tr("Background of the widgets")

        SettingsChoice {
            // search: тло матовий прозорий скло без тла background glass none
            title: Translation.tr("Look")
            currentValue: page.desktop.style
            onSelected: newValue => page.desktop.style = newValue
            options: [
                { displayName: Translation.tr("Frosted look"), icon: "blur_on", value: "material" },
                { displayName: Translation.tr("Transparent look"), icon: "water_drop", value: "clear" },
                { displayName: Translation.tr("No background"), icon: "hide_source", value: "none" }
            ]
        }
        SettingsSlider {
            // search: прозорість непрозорість віджетів opacity widgets
            shown: page.desktop.style !== "none"
            enabled: !page.plain
            icon: "opacity"
            label: Translation.tr("Transparency")
            note: page.plain || (Theme.dark && value > 26 ? Translation.tr("On a bright wallpaper widgets are darker, so that the text can be read") : "")
            value: page.general.transparency
            resettable: true
            changed: page.desktop.transparency >= 0
            onEdited: newValue => page.desktop.transparency = Math.round(newValue)
            onReset: page.desktop.transparency = -1
        }
        SettingsSlider {
            // search: розмиття тла віджетів blur widgets
            shown: page.desktop.style !== "none"
            enabled: !page.plain
            icon: "blur_on"
            label: Translation.tr("Blur")
            value: page.general.blur
            resettable: true
            changed: page.desktop.blur >= 0
            onEdited: newValue => page.desktop.blur = Math.round(newValue)
            onReset: page.desktop.blur = -1
        }
    }

    ContentSection {
        id: list
        icon: "tune"
        title: Translation.tr("Widget options")
        readonly property string chosen: page.shown // In a SettingsLink `page` is its own property
        function choose(id: string): void { page.wanted = id; }

        component Pick: SettingsLink {
            required property string of
            symbol: "check"
            symbolShown: list.chosen === of
            role: Accessible.RadioButton
            Accessible.checkable: true
            Accessible.checked: list.chosen === of
            onClicked: list.choose(of)
        }
        Pick {
            // search: параметри віджета календар погода система батарея музика завдання нотатка фото widget options
            of: "clock"
            icon: "schedule"
            label: Translation.tr("Clock on the lock screen")
            note: page.clock.enable ? "" : Translation.tr("Is off")
        }
        Repeater {
            model: ScriptModel { values: page.placed.map(entry => entry.id) }
            Pick {
                required property string modelData
                readonly property var entry: DesktopWidgets.known[modelData] ?? null
                of: modelData
                icon: DesktopWidgets.types[entry?.type]?.icon ?? ""
                label: DesktopWidgets.types[entry?.type]?.name ?? ""
                note: [DesktopWidgets.variantOf(entry), entry ? DesktopWidgets.sizeNames[DesktopWidgets.sizeOf(entry)] ?? Translation.tr("Custom size") : "", Quickshell.screens.length > 1 ? entry?.screen : ""].filter(text => text).join(", ")
            }
        }
    }

    Loader {
        Layout.fillWidth: true
        active: page.shown !== "clock"
        visible: active
        sourceComponent: WidgetSection { itemId: page.shown }
    }

    RevealColumn {
        id: clockPart
        Layout.fillWidth: true
        visible: page.shown === "clock"
        gap: 24

        ContentSection {
            icon: "lock_clock"
            title: Translation.tr("Clock on the lock screen")

            SettingsOption {
                // search: екран блокування lock screen clock
                icon: "lock_clock"
                label: Translation.tr("Show the clock")
                value: page.clock.enable
                onEdited: newValue => page.clock.enable = newValue
            }
            SettingsChoice {
                // search: стиль заблокований lock screen clock style
                shown: page.clock.enable
                enabled: page.lockStyleUsed
                title: Translation.tr("Look")
                note: page.lockStyleUsed ? ""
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
                shown: page.clock.enable && page.lockStyleUsed
                title: Translation.tr("Clock position")
                note: page.clock.placementStrategy === "free" ? Translation.tr("At the last place where you dragged it") : Translation.tr("The place is picked automatically from the wallpaper")
                currentValue: page.clock.placementStrategy
                onSelected: newValue => page.clock.placementStrategy = newValue
                options: [
                    { displayName: Translation.tr("Free"), value: "free" },
                    { displayName: Translation.tr("Calm area"), value: "leastBusy" },
                    { displayName: Translation.tr("Busy area"), value: "mostBusy" }
                ]
            }
        }

    }

    RevealColumn {
        id: digitalPart
        Layout.fillWidth: true
        visible: page.digitalUsed
        gap: 24

        ContentSection {
            shown: page.digitalUsed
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
                shown: !page.digital.vertical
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
            shown: page.digitalUsed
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

    }
    RevealColumn {
        id: cookiePart
        Layout.fillWidth: true
        visible: page.cookieUsed
        gap: 24

        ContentSection {
            shown: page.cookieUsed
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
            shown: page.cookieUsed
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
                shown: page.cookie.dialNumberStyle === "dots" || page.cookie.dialNumberStyle === "full"
                icon: "brightness_7"
                label: Translation.tr("Inner circle with hour marks")
                value: page.cookie.hourMarks
                onEdited: newValue => page.cookie.hourMarks = newValue
            }
            SettingsOption {
                // search: digits time
                shown: page.cookie.dialNumberStyle !== "numbers"
                icon: "timer_10"
                label: Translation.tr("Time in digits in the middle")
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

    }
    RevealColumn {
        id: quotePart
        Layout.fillWidth: true
        visible: page.digitalUsed || page.cookieUsed && page.shown === "clock"
        gap: 24

        ContentSection {
            icon: "format_quote"
            title: Translation.tr("Quote")

            SettingsOption {
                // search: текст напис quote
                icon: "format_quote"
                label: Translation.tr("Show a quote below the clock")
                value: page.clock.quote.enable
                onEdited: newValue => page.clock.quote.enable = newValue
            }
            SettingsField {
                // search: quote text
                shown: page.clock.quote.enable
                wide: true
                title: Translation.tr("Quote text")
                prompt: Translation.tr("Any text")
                value: page.clock.quote.text
                onEdited: newValue => page.clock.quote.text = newValue
            }
        }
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
