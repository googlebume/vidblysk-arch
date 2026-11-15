import QtQuick

/**
 * TextFormattingCommands: the state of the text and the items for a menu. Has no look.
 *
 *   STextFormattingMenu { id: format }
 *   SMenuButton { text: "Формат"; items: format.items }      SText { weight: format.bold ? 700 : 400 }
 */
QtObject {
    id: root
    property bool bold: false
    property bool italic: false
    property bool underline: false
    property bool strikethrough: false
    property string alignment: "leading" // leading, center, trailing, justified
    property int size: 13
    readonly property int minimum: 9
    readonly property int maximum: 48
    readonly property var items: [
        { text: Theme.tr("Шрифт"), icon: "font_download", items: [
            { text: Theme.tr("Жирний"), icon: "format_bold", shortcut: "Ctrl+B", checked: bold, action: () => bold = !bold },
            { text: Theme.tr("Курсив"), icon: "format_italic", shortcut: "Ctrl+I", checked: italic, action: () => italic = !italic },
            { text: Theme.tr("Підкреслений"), icon: "format_underlined", shortcut: "Ctrl+U", checked: underline, action: () => underline = !underline },
            { text: Theme.tr("Закреслений"), icon: "strikethrough_s", checked: strikethrough, action: () => strikethrough = !strikethrough }, "-",
            { text: Theme.tr("Більший"), icon: "text_increase", shortcut: "Ctrl++", enabled: size < maximum, keepsOpen: true, action: () => size = Math.min(maximum, size + 1) },
            { text: Theme.tr("Менший"), icon: "text_decrease", shortcut: "Ctrl+-", enabled: size > minimum, keepsOpen: true, action: () => size = Math.max(minimum, size - 1) }
        ] },
        { text: Theme.tr("Вирівнювання"), icon: "format_align_left", items: [["leading", Theme.tr("По лівому краю"), "format_align_left", "Ctrl+{"], ["center", Theme.tr("По центру"), "format_align_center", "Ctrl+|"],
            ["trailing", Theme.tr("По правому краю"), "format_align_right", "Ctrl+}"], ["justified", Theme.tr("По ширині"), "format_align_justify", undefined]]
            .map(a => ({ text: a[1], icon: a[2], shortcut: a[3], checked: alignment === a[0], action: () => alignment = a[0] })) }
    ]
}
