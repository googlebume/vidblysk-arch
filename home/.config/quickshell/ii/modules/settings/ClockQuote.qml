import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/** The line of text below a clock. */
ContentSection {
    id: root
    required property var options // Of the clocks of the desktop or of the lock screen
    icon: "format_quote"
    title: Translation.tr("Quote")

    SettingsOption {
        // search: текст напис quote
        icon: "format_quote"
        label: Translation.tr("Show a quote below the clock")
        value: root.options.enable
        onEdited: newValue => root.options.enable = newValue
    }
    SettingsField {
        // search: quote text
        shown: root.options.enable
        wide: true
        title: Translation.tr("Quote text")
        prompt: Translation.tr("Any text")
        value: root.options.text
        onEdited: newValue => root.options.text = newValue
    }
}
