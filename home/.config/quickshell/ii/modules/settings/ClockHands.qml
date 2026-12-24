import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/** How a clock with hands looks. `options`: of the clocks of the desktop or of the lock screen. */
RevealColumn {
    id: root
    required property var options
    Layout.fillWidth: true
    gap: 24

    ContentSection {
        icon: "cookie"
        title: Translation.tr("Clock shape")

        SettingsNumber {
            // search: форма кути печиво sides cookie shape
            icon: "add_triangle"
            label: Translation.tr("Number of scallops")
            from: 0
            to: 40
            value: root.options.sides
            onEdited: newValue => root.options.sides = newValue
        }
        SettingsOption {
            // search: sine wave
            icon: "airwave"
            label: Translation.tr("Softer scallops")
            note: Translation.tr("The edge is more even with any number of them, but the shape changes less smoothly")
            value: root.options.useSineCookie
            onEdited: newValue => root.options.useSineCookie = newValue
        }
        SettingsOption {
            // search: rotate обертання
            enabled: !Appearance.reduceMotion
            icon: "autoplay"
            label: Translation.tr("Rotate constantly")
            note: enabled ? Translation.tr("Puts a heavy load on the graphics card and drains the battery faster") : Translation.tr("Off because “Reduce motion” is on")
            value: root.options.constantlyRotate
            onEdited: newValue => root.options.constantlyRotate = newValue
        }
        SettingsOption {
            // search: ai gemini штучний інтелект автоматично
            shown: root.options.aiStyling !== undefined // Only on the desktop
            icon: "wand_stars"
            label: Translation.tr("Match the look to the wallpaper (Gemini)")
            note: Translation.tr("A smaller copy of the wallpaper is sent to Google. Needs a Gemini key, which you enter in the left sidebar")
            value: root.options.aiStyling ?? false
            onEdited: newValue => root.options.aiStyling = newValue
        }
    }

    ContentSection {
        icon: "radio"
        title: Translation.tr("Dial and hands")

        SettingsChoice {
            // search: dial style numbers
            title: Translation.tr("Dial")
            currentValue: root.options.dialNumberStyle
            onSelected: newValue => {
                root.options.dialNumberStyle = newValue;
                if (newValue !== "dots" && newValue !== "full") root.options.hourMarks = false;
                if (newValue === "numbers") root.options.timeIndicators = false;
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
            shown: root.options.dialNumberStyle === "dots" || root.options.dialNumberStyle === "full"
            icon: "brightness_7"
            label: Translation.tr("Inner circle with hour marks")
            value: root.options.hourMarks
            onEdited: newValue => root.options.hourMarks = newValue
        }
        SettingsOption {
            // search: digits time
            shown: root.options.dialNumberStyle !== "numbers"
            icon: "timer_10"
            label: Translation.tr("Time in digits in the middle")
            value: root.options.timeIndicators
            onEdited: newValue => root.options.timeIndicators = newValue
        }
        SettingsChoice {
            // search: hour hand
            title: Translation.tr("Hour hand")
            currentValue: root.options.hourHandStyle
            onSelected: newValue => root.options.hourHandStyle = newValue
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
            currentValue: root.options.minuteHandStyle
            onSelected: newValue => root.options.minuteHandStyle = newValue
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
            currentValue: root.options.secondHandStyle
            onSelected: newValue => root.options.secondHandStyle = newValue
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
            currentValue: root.options.dateStyle
            onSelected: newValue => root.options.dateStyle = newValue
            options: [
                { displayName: Translation.tr("None"), value: "hide" },
                { displayName: Translation.tr("Bubbles"), value: "bubble" },
                { displayName: Translation.tr("Along the edge"), value: "border" },
                { displayName: Translation.tr("Rectangle"), value: "rect" }
            ]
        }
    }
}
