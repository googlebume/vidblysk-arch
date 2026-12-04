pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

// The shell draws its surfaces with Appearance.glass. Blur, shadows and windows are up to ~/.config/hypr/custom/apple.lua.
ContentPage {
    id: page
    forceWidth: true

    readonly property var apple: Config.options.appearance.apple
    readonly property var terminal: Config.options.appearance.terminal
    readonly property bool solid: apple.glass === "solid"
    readonly property string locked: apple.increaseContrast ? Translation.tr("When the contrast is increased, panels are almost opaque") : ""
    readonly property list<string> surfaceKeys: ["menuBar", "dock", "leftSidebar", "rightSidebar", "barPopups", "notifications", "osd", "search",
        "mediaControls", "cheatsheet", "overlay", "wallpaperSelector", "osk", "session", "settings", "qtApps"]
    readonly property bool allCommon: surfaceKeys.every(key => apple.surfaces[key] < 0)

    // Transparency of one surface: follows the common one until it's moved, the button on the right returns it there
    component SurfaceRow: SettingsSlider {
        required property var modelData
        readonly property string key: modelData.key
        // A tinted or a clear menu bar has no glass
        readonly property bool noGlass: key === "menuBar" && !Config.options.bar.vertical && page.apple.menuBarStyle !== "glass"
        readonly property bool noPanel: key === "dock" && Appearance.glass.dock.style === "none"
        readonly property bool ownUsual: key === "dock" && Appearance.glass.dock.style === "clear" // The style has a level of its own
        shown: !page.solid
        enabled: !page.locked && !noGlass && !noPanel
        icon: modelData.icon
        label: modelData.label
        note: noGlass ? Translation.tr("This works with the “%1” background. Select it on the page “%2”.").arg(Translation.tr("Frosted glass")).arg(Translation.tr("Menu bar"))
            : noPanel ? Translation.tr("The Dock has no background. Select another style on the page “%1”.").arg("Dock") : modelData.note ?? ""
        to: Math.round(Appearance.glass[key].limit * 100)
        value: Math.round(Appearance.glass[key].transparency * 100)
        resettable: true
        changed: page.apple.surfaces[key] >= 0
        resetHint: ownUsual ? Translation.tr("Restore the default value") : Translation.tr("Use the general level")
        tint: changed ? Theme.accent : Theme.label2
        valueWidth: 88
        format: v => changed || ownUsual ? `${Math.round(v)}%` : Translation.tr("General level")
        onEdited: newValue => page.apple.surfaces[key] = newValue
        onReset: page.apple.surfaces[key] = -1
    }

    ContentSection {
        icon: "blur_on"
        // search: overall
        title: Translation.tr("General transparency")

        SettingsChoice {
            // search: скло панелі glass transparency opacity
            title: Translation.tr("Glass")
            note: page.solid ? "" : page.locked
            currentValue: page.apple.glass
            onSelected: newValue => {
                if (newValue === "custom") page.apple.glassLevel = Math.round(Appearance.glassTransparency * 100); // Goes on from what is seen now
                page.apple.glass = newValue;
            }
            options: [
                { displayName: Translation.tr("Transparent"), value: "clear" },
                { displayName: Translation.tr("Standard glass"), value: "regular" },
                { displayName: Translation.tr("Custom"), value: "custom" },
                { displayName: Translation.tr("No transparency"), value: "solid" }
            ]
        }
        SettingsOption {
            // search: заломлення лінза рідке скло liquid glass refraction lens simple
            shown: !page.solid
            enabled: !page.apple.increaseContrast
            icon: "water_drop"
            label: Translation.tr("Liquid glass")
            note: enabled ? Translation.tr("The edges of panels and buttons bend the background and reflect light. When this is off, the glass has only blur.") : page.locked
            value: page.apple.refraction
            onEdited: newValue => page.apple.refraction = newValue
        }
        SettingsLink {
            // search: рівень сила розмиття заломлення level percent blur strength refraction
            icon: "tune"
            label: Translation.tr("Level, blur and refraction")
            note: Translation.tr("With a sample")
            page: "controls"
            target: Translation.tr("Transparency level")
        }
        RowLayout {
            id: generalRow
            readonly property Reveal reveal: Reveal { row: generalRow; shown: !page.solid }
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 10
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: page.allCommon ? Translation.tr("All panels use the general level") : Translation.tr("Some panels have a custom level")
                color: Appearance.colors.colSubtext
            }
            SButton {
                enabled: !page.allCommon
                intent: "change"
                // search: overall
                text: Translation.tr("Use the general level for all")
                onTriggered: page.surfaceKeys.forEach(key => page.apple.surfaces[key] = -1)
            }
        }
    }

    ContentSection {
        shown: !page.solid
        icon: "toolbar"
        title: Translation.tr("Menu bar, Dock and notifications")

        Repeater {
            model: [
                { key: "menuBar", icon: "toolbar", label: Translation.tr("Menu bar") },
                { key: "dock", icon: "call_to_action", label: "Dock", note: Translation.tr("Also window previews") },
                { key: "barPopups", icon: "expand_circle_down", label: Translation.tr("Menus and tooltips of the menu bar") },
                { key: "notifications", icon: "notifications", label: Translation.tr("Notifications") },
                { key: "osd", icon: "volume_up", label: Translation.tr("Volume and brightness") }
            ]
            SurfaceRow {}
        }
    }

    ContentSection {
        shown: !page.solid
        icon: "side_navigation"
        title: Translation.tr("Panels")

        Repeater {
            model: [
                { key: "leftSidebar", icon: "left_panel_open", label: Translation.tr("Left sidebar") },
                { key: "rightSidebar", icon: "right_panel_open", label: Translation.tr("Right sidebar") },
                { key: "search", icon: "search", label: Translation.tr("Search and overview") },
                { key: "mediaControls", icon: "music_note", label: Translation.tr("Media controls") },
                { key: "wallpaperSelector", icon: "wallpaper", label: Translation.tr("Wallpaper selection") },
                { key: "session", icon: "power_settings_new", label: Translation.tr("Power screen") }
            ]
            SurfaceRow {}
        }
    }

    ContentSection {
        shown: !page.solid
        icon: "widgets"
        title: Translation.tr("Other")

        Repeater {
            model: [
                { key: "cheatsheet", icon: "keyboard_command_key", label: Translation.tr("List of keyboard shortcuts") },
                { key: "overlay", icon: "stacks", label: Translation.tr("Overlay") },
                { key: "osk", icon: "keyboard", label: Translation.tr("On-screen keyboard") },
                { key: "settings", icon: "settings", label: Translation.tr("Sidebar of this window") }
            ]
            SurfaceRow {}
        }
    }

    ContentSection {
        icon: "select_window"
        title: Translation.tr("App windows")

        Repeater {
            model: [
                { key: "qtApps", icon: "folder", label: Translation.tr("KDE apps"), note: Translation.tr("Background of Dolphin and other KDE apps") }
            ]
            SurfaceRow {}
        }
        SettingsSlider {
            // search: прозорість вікон active window opacity
            icon: "select_window"
            label: Translation.tr("Active window")
            note: Translation.tr("All apps and their text. Full-screen windows are always opaque.")
            from: 0
            to: 50
            value: Math.round((1 - activeOpacity.value) * 100)
            onEdited: newValue => activeOpacity.set(1 - newValue / 100)
            onCommitted: newValue => { if (newValue <= 0) activeOpacity.reset(); }
        }
        SettingsSlider {
            // search: прозорість вікон inactive window opacity
            icon: "select_window_off"
            label: Translation.tr("Inactive windows")
            from: 0
            to: 50
            value: Math.round((1 - inactiveOpacity.value) * 100)
            onEdited: newValue => inactiveOpacity.set(1 - newValue / 100)
            onCommitted: newValue => { if (newValue <= 0) inactiveOpacity.reset(); }
        }
        SettingsOption {
            // search: window blur
            readonly property bool opaque: activeOpacity.value >= 1 && inactiveOpacity.value >= 1
            shown: !page.solid && !opaque
            icon: "blur_on"
            label: Translation.tr("Blur behind windows")
            note: Translation.tr("The text is easier to read, but the graphics card does more work")
            value: page.apple.windowBlur
            onEdited: newValue => page.apple.windowBlur = newValue
        }
    }

    ContentSection {
        icon: "terminal"
        title: Translation.tr("Terminal")

        SettingsSlider {
            // search: консоль kitty foot terminal opacity
            readonly property bool themed: Config.options.appearance.wallpaperTheming.enableTerminal
            enabled: themed
            icon: "terminal"
            label: Translation.tr("Terminal transparency")
            note: themed ? "" : Translation.tr("Turn on terminal colors on the page “%1” first").arg(Translation.tr("Advanced"))
            from: 0
            to: 60
            stepSize: 5
            value: 100 - page.terminal.opacity
            onEdited: newValue => page.terminal.opacity = 100 - newValue
        }
        SettingsOption {
            // search: terminal liquid glass refraction заломлення рідке скло
            readonly property bool opaque: page.terminal.opacity >= 100
            shown: !opaque && !page.solid && page.apple.refraction
            enabled: !page.apple.increaseContrast
            icon: "water_drop"
            label: Translation.tr("Liquid glass in the terminal")
            note: page.locked
            value: page.terminal.refraction
            onEdited: newValue => page.terminal.refraction = newValue
        }
        SettingsOption {
            // search: terminal blur
            readonly property bool opaque: page.terminal.opacity >= 100
            readonly property bool included: page.terminal.refraction && page.apple.refraction && !page.apple.increaseContrast
            shown: !opaque && !page.solid
            enabled: !included
            icon: "blur_on"
            label: Translation.tr("Blur behind the terminal")
            note: included ? Translation.tr("Liquid glass includes blur") : ""
            value: page.terminal.blur
            onEdited: newValue => page.terminal.blur = newValue
        }
    }

    ContentSection {
        shown: !page.solid
        icon: "blur_circular"
        title: Translation.tr("Blur")

        SettingsChoice {
            // search: blur quality продуктивність
            title: Translation.tr("Blur quality")
            note: Translation.tr("At a lower quality, the graphics card does less work")
            currentValue: page.apple.blur
            onSelected: newValue => page.apple.blur = newValue
            options: [
                { displayName: Translation.tr("Low"), value: "light" },
                { displayName: Translation.tr("Medium quality"), value: "balanced" },
                { displayName: Translation.tr("High"), value: "rich" }
            ]
        }
        SettingsSlider {
            // search: колір vibrancy saturation
            icon: "palette"
            label: Translation.tr("Color saturation behind glass")
            value: page.apple.blurVibrancy
            onEdited: newValue => page.apple.blurVibrancy = newValue
        }
        SettingsSlider {
            // search: шум noise grain
            icon: "grain"
            label: Translation.tr("Grain")
            note: Translation.tr("Light noise that hides bands in gradients")
            from: 0
            to: 10
            stepSize: 0.5
            format: v => `${v.toLocaleString(Qt.locale(Translation.languageCode), "f", v % 1 ? 1 : 0)}%`
            value: page.apple.blurNoise
            onEdited: newValue => page.apple.blurNoise = newValue
        }
    }

    ContentSection {
        icon: "ev_shadow"
        title: Translation.tr("Edges and shadows")

        SettingsOption {
            // search: відблиск specular rim
            enabled: !page.apple.increaseContrast
            icon: "flare"
            label: Translation.tr("Edge highlight")
            note: enabled ? "" : Translation.tr("When the contrast is increased, clear borders replace it")
            value: page.apple.specular
            onEdited: newValue => page.apple.specular = newValue
        }
        SettingsOption {
            // search: shadows
            icon: "ev_shadow"
            label: Translation.tr("Shadows")
            value: page.apple.shadows
            onEdited: newValue => page.apple.shadows = newValue
        }
        SettingsSlider {
            // search: shadow strength
            shown: page.apple.shadows
            icon: "contrast"
            label: Translation.tr("Shadow strength")
            from: 10
            to: 100
            stepSize: 5
            value: page.apple.shadowStrength
            onEdited: newValue => page.apple.shadowStrength = newValue
        }
    }

    HyprOption {
        id: activeOpacity
        key: "decoration:active_opacity"
        fallback: 1
    }
    HyprOption {
        id: inactiveOpacity
        key: "decoration:inactive_opacity"
        fallback: 1
    }
}
