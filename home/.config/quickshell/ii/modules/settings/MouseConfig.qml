pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.kit

ContentPage {
    id: page
    forceWidth: true

    readonly property var options: [speed, acceleration, scrollFactor, naturalScroll, leftHanded, followMouse, middlePaste, hideIdle, hideTyping]
    readonly property list<string> keys: [...options.map(option => option.key), "cursor_theme:name", "cursor_theme:size"]
    HyprOption { id: speed; key: "input:sensitivity"; fallback: 0 }
    HyprOption { id: acceleration; key: "input:accel_profile"; fallback: "" }
    HyprOption { id: scrollFactor; key: "input:scroll_factor"; fallback: 1 }
    HyprOption { id: naturalScroll; key: "input:natural_scroll"; fallback: false }
    HyprOption { id: leftHanded; key: "input:left_handed"; fallback: false }
    HyprOption { id: followMouse; key: "input:follow_mouse"; fallback: 1 }
    HyprOption { id: middlePaste; key: "misc:middle_click_paste"; fallback: true }
    HyprOption { id: hideIdle; key: "cursor:inactive_timeout"; fallback: 0 }
    HyprOption { id: hideTyping; key: "cursor:hide_on_key_press"; fallback: false }

    // Kept next to the Hyprland options, applied at login by hyprland/execs.lua. The defaults are in shellOverrides/settings.lua
    readonly property string cursorTheme: HyprSettings.values["cursor_theme:name"] ?? "Bibata-Modern-Classic"
    readonly property int cursorSize: HyprSettings.values["cursor_theme:size"] ?? 24
    property list<string> cursorThemes: []
    function setCursor(name: string, size: int): void {
        HyprSettings.setMany({ "cursor_theme:name": name, "cursor_theme:size": size });
        showCursor();
    }
    function showCursor(): void { // Hyprland passes it on to GTK apps by itself
        Quickshell.execDetached(["hyprctl", "setcursor", page.cursorTheme, String(page.cursorSize)]);
    }
    Process {
        running: true
        command: [Quickshell.shellPath("scripts/hyprland/cursor_themes.sh")]
        stdout: StdioCollector {
            onStreamFinished: page.cursorThemes = text.split("\n").filter(name => name)
        }
    }

    property list<var> mice: []
    property bool micePolled: false
    readonly property list<var> batteries: UPower.devices.values.filter(device => device.type === UPowerDeviceType.Mouse)
    function batteryOf(mouse: var): var {
        const words = text => text.toLowerCase().replace(/[^a-z0-9]+/g, " ").trim();
        return batteries.find(device => device.model && (words(mouse.title).includes(words(device.model)) || words(device.model).includes(words(mouse.title))))
            ?? (batteries.length === 1 && mice.length === 1 ? batteries[0] : null);
    }
    Timer { // Hyprland doesn't tell when a device comes or goes
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: devicesProc.running = true
    }
    Process {
        id: devicesProc
        command: [Quickshell.shellPath("scripts/hyprland/pointer_devices.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text) return;
                const found = JSON.parse(text).mice;
                if (JSON.stringify(found) !== JSON.stringify(page.mice)) page.mice = found;
                page.micePolled = true;
            }
        }
    }

    ContentSection {
        title: Translation.tr("Connected mice")
        icon: "mouse"
        Repeater {
            model: page.mice
            DeviceRow {
                required property var modelData
                readonly property var battery: page.batteryOf(modelData)
                icon: "mouse"
                active: true
                name: modelData.title
                status: battery ? Translation.tr("Battery: %1%").arg(Math.round(battery.percentage * 100)) : ""
            }
        }
        SettingsNote {
            visible: page.mice.length === 0
            text: page.micePolled ? Translation.tr("No mouse found. The shell saves the changes. They apply when you connect a mouse.") : Translation.tr("Searching…")
        }
    }

    ContentSection {
        title: Translation.tr("Pointer")
        icon: "arrow_selector_tool"
        SettingsSlider {
            // search: чутливість курсора мишки sensitivity pointer speed dpi
            icon: "speed"
            label: Translation.tr("Pointer speed")
            note: Translation.tr("Also for the touchpad, if it does not have a custom speed")
            from: -1
            to: 1
            stepSize: 0.05
            format: v => `${Math.round((v + 1) * 50)}%`
            value: speed.value
            onCommitted: newValue => speed.set(newValue)
        }
        SettingsOption {
            // search: акселерація прискорення acceleration adaptive flat профіль
            icon: "trending_up"
            label: Translation.tr("Pointer acceleration")
            note: Translation.tr("The pointer goes farther when you move the mouse faster. Turn this off for games.")
            value: acceleration.value !== "flat"
            onEdited: newValue => acceleration.set(newValue ? "adaptive" : "flat")
        }
        SettingsOption {
            // search: шульга ліва рука поміняти кнопки left handed swap buttons
            icon: "back_hand"
            label: Translation.tr("Left-handed mode")
            note: Translation.tr("The left and right buttons change places, also on the touchpad")
            value: leftHanded.value
            onEdited: newValue => leftHanded.set(newValue)
        }
        SettingsOption {
            // search: фокус слідує за мишею follow mouse focus hover наведення
            icon: "select_window"
            label: Translation.tr("Activate the window below the pointer")
            note: Translation.tr("When this is off, click a window to activate it")
            value: followMouse.value === 1
            onEdited: newValue => followMouse.set(newValue ? 1 : 2)
        }
        SettingsOption {
            // search: середня кнопка вставити виділене middle click paste primary selection вставлення middle-click paste
            icon: "content_paste"
            label: Translation.tr("Paste with the middle button")
            note: Translation.tr("Click the wheel to paste the last selected text")
            value: middlePaste.value
            onEdited: newValue => middlePaste.set(newValue)
        }
    }

    ContentSection {
        title: Translation.tr("Scroll wheel")
        icon: "swipe_vertical"
        SettingsSlider {
            // search: скрол колесо scroll speed wheel lines
            icon: "unfold_more"
            label: Translation.tr("Scrolling speed")
            note: Translation.tr("Number of lines for one wheel step")
            from: 1
            to: 15
            format: v => Translation.tr("Lines: %1").arg(Math.round(v))
            value: Math.round(scrollFactor.value * 3) // Apps scroll by 3 lines when the factor is 1
            onCommitted: newValue => scrollFactor.set(Number((newValue / 3).toFixed(2)))
        }
        SettingsOption {
            // search: природний скрол напрямок інвертувати natural scroll reverse direction
            icon: "swap_vert"
            label: Translation.tr("Natural scrolling")
            note: Translation.tr("The content moves in the direction of the wheel, as on a phone. The touchpad has a separate setting.")
            value: naturalScroll.value
            onEdited: newValue => naturalScroll.set(newValue)
        }
        SettingsOption {
            // search: faster scroll shell panels бічна панель скрол separate окрема
            icon: "side_navigation"
            label: Translation.tr("Custom speed in panels")
            note: Translation.tr("For the sidebars, menus and this window. For the mouse and the touchpad.")
            value: Config.options.interactions.scrolling.fasterTouchpadScroll
            onEdited: newValue => Config.options.interactions.scrolling.fasterTouchpadScroll = newValue
        }
        SettingsSlider {
            // search: mouse scroll factor panels скрол мишею в панелях
            shown: Config.options.interactions.scrolling.fasterTouchpadScroll
            icon: "mouse"
            label: Translation.tr("Wheel step in panels")
            from: 40
            to: 400
            stepSize: 20
            format: v => Translation.tr("%1 px").arg(Math.round(v))
            value: Config.options.interactions.scrolling.mouseScrollFactor
            onCommitted: newValue => Config.options.interactions.scrolling.mouseScrollFactor = newValue
        }
    }

    ContentSection {
        title: Translation.tr("Pointer appearance")
        icon: "palette"
        SettingsPicker {
            // search: тема курсора стиль cursor theme bibata
            title: Translation.tr("Pointer theme")
            note: Translation.tr("Open apps can show the old theme until you restart them")
            options: page.cursorThemes.map(name => ({ displayName: name.replace(/[-_]/g, " "), value: name }))
            currentValue: page.cursorTheme
            placeholder: page.cursorTheme
            onSelected: newValue => page.setCursor(newValue, page.cursorSize)
        }
        SettingsChoice {
            // search: великий курсор cursor size
            title: Translation.tr("Pointer size")
            options: [
                { displayName: Translation.tr("Standard"), value: 24 },
                { displayName: Translation.tr("Medium size"), value: 32 },
                { displayName: Translation.tr("Large"), value: 48 },
                { displayName: Translation.tr("Largest"), value: 64 }
            ]
            currentValue: page.cursorSize
            onSelected: newValue => page.setCursor(page.cursorTheme, newValue)
        }
        SettingsChoice {
            // search: сховати курсор бездіяльність hide cursor idle timeout
            title: Translation.tr("Hide the pointer when it does not move")
            options: [
                { displayName: Translation.tr("Never"), value: 0 },
                { displayName: Translation.tr("%1 s").arg(3), value: 3 },
                { displayName: Translation.tr("%1 s").arg(5), value: 5 },
                { displayName: Translation.tr("%1 s").arg(10), value: 10 },
                { displayName: Translation.tr("%1 s").arg(30), value: 30 }
            ]
            currentValue: hideIdle.value
            onSelected: newValue => hideIdle.set(newValue)
        }
        SettingsOption {
            // search: сховати курсор hide cursor typing key press набір курсор
            icon: "keyboard"
            label: Translation.tr("Hide the pointer while you type")
            note: Translation.tr("The pointer appears again when you move the mouse")
            value: hideTyping.value
            onEdited: newValue => hideTyping.set(newValue)
        }
    }

    SButton {
        Layout.alignment: Qt.AlignRight
        text: Translation.tr("Restore defaults")
        intent: "change"
        enabled: page.keys.some(key => HyprSettings.values[key] !== undefined)
        onTriggered: {
            HyprSettings.reset(page.keys);
            page.showCursor();
        }
    }
}
