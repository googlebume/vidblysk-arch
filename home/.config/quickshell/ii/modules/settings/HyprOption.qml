import QtQuick
import qs.services
import qs.modules.common.models.hyprland

/**
 * A Hyprland option as the UI needs it: `value` follows set() at once, and is what Hyprland uses until something is chosen.
 *   HyprOption { id: naturalScroll; key: "input:natural_scroll"; fallback: false }
 *   SettingsOption { value: naturalScroll.value; onEdited: newValue => naturalScroll.set(newValue) }
 */
QtObject {
    id: root
    required property string key
    property var fallback // Until Hyprland answers
    readonly property bool chosen: HyprSettings.values[key] !== undefined
    readonly property var value: chosen ? HyprSettings.values[key] : (current.value ?? fallback)
    function set(newValue: var): void { HyprSettings.set(key, newValue); }
    function reset(): void { HyprSettings.reset([key]); }

    // "device:" and "monitor:" keys are not options, Hyprland can't be asked about them this way
    readonly property HyprlandConfigOption current: HyprlandConfigOption { key: root.key }
}
