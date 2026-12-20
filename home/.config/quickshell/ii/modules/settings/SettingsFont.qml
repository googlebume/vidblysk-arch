import QtQuick
import qs.services

/** A font, wherever one is chosen: type to search or take it from the list. Applied only if the system has it. */
SettingsField {
    id: root
    signal chosen(string family)
    function named(name: string): string {
        return Qt.fontFamilies().find(family => family.toLowerCase() === name.trim().toLowerCase()) ?? "";
    }
    hint: Translation.tr("Press Enter to apply")
    suggestions: [...new Set(Qt.fontFamilies())].sort((a, b) => a.localeCompare(b))
    ownValues: false
    check: text => named(text) ? "" : Translation.tr("This font is not installed. Correct the name or install the font.")
    onEdited: text => root.chosen(named(text))
}
