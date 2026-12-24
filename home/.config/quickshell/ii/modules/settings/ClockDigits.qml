import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/** How a clock with digits looks. `options`: of the clocks of the desktop or of the lock screen. */
RevealColumn {
    id: root
    required property var options
    Layout.fillWidth: true
    gap: 24

    ContentSection {
        icon: "timer_10"
        title: Translation.tr("Digital clock options")

        SettingsOption {
            // search: date
            icon: "date_range"
            label: Translation.tr("Show the date")
            value: root.options.showDate
            onEdited: newValue => root.options.showDate = newValue
        }
        SettingsOption {
            // search: вертикально стовпчик vertical
            icon: "vertical_distribute"
            label: Translation.tr("Minutes below hours")
            value: root.options.vertical
            onEdited: newValue => root.options.vertical = newValue
        }
        SettingsOption {
            // search: align вирівнювання
            shown: !root.options.vertical
            icon: "format_align_left"
            label: Translation.tr("Align by position on the screen")
            note: Translation.tr("Text aligns left on the left side of the screen and right on the right side")
            value: root.options.adaptiveAlignment
            onEdited: newValue => root.options.adaptiveAlignment = newValue
        }
        SettingsOption {
            // search: анімація animation
            icon: "animation"
            label: Translation.tr("Animate digits")
            value: root.options.animateChange
            onEdited: newValue => root.options.animateChange = newValue
        }
    }

    ContentSection {
        icon: "text_format"
        title: Translation.tr("Digital clock font")

        SettingsFont {
            // search: font family
            title: Translation.tr("Font")
            value: root.options.font.family
            onChosen: family => root.options.font.family = family
        }
        SettingsSlider {
            // search: font size
            icon: "format_size"
            label: Translation.tr("Size")
            from: 50
            to: 700
            format: v => `${Math.round(v)}`
            value: root.options.font.size
            onEdited: newValue => root.options.font.size = newValue
        }
        SettingsSlider {
            // search: жирність товщина font weight bold
            icon: "format_bold"
            label: Translation.tr("Weight")
            from: 1
            to: 1000
            format: v => `${Math.round(v)}`
            value: root.options.font.weight
            onEdited: newValue => root.options.font.weight = newValue
        }
        SettingsSlider {
            // search: font width
            icon: "fit_width"
            label: Translation.tr("Letter width")
            note: Translation.tr("Only works with fonts that support it, such as Google Sans Flex")
            from: 25
            to: 125
            value: root.options.font.width
            onEdited: newValue => root.options.font.width = newValue
        }
        SettingsSlider {
            // search: font roundness
            icon: "line_curve"
            label: Translation.tr("Letter roundness")
            note: Translation.tr("This also depends on the font")
            value: root.options.font.roundness
            onEdited: newValue => root.options.font.roundness = newValue
        }
    }
}
