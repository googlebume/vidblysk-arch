pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// The shell draws its surfaces with Appearance.glass. Blur, shadows and windows are up to ~/.config/hypr/custom/apple.lua.
ContentPage {
    id: page
    forceWidth: true

    readonly property var apple: Config.options.appearance.apple
    readonly property var terminal: Config.options.appearance.terminal
    readonly property bool solid: apple.glass === "solid"
    readonly property string locked: solid ? Translation.tr("Transparency is off") : apple.increaseContrast ? Translation.tr("With increased contrast, panels are nearly opaque") : ""
    readonly property list<string> surfaceKeys: ["menuBar", "dock", "leftSidebar", "rightSidebar", "barPopups", "notifications", "osd", "search",
        "mediaControls", "cheatsheet", "overlay", "wallpaperSelector", "osk", "session", "settings", "qtApps"]
    readonly property bool allCommon: surfaceKeys.every(key => apple.surfaces[key] < 0)

    // Transparency of one surface: follows the common one until it's moved, the button on the right returns it there
    component SurfaceRow: ColumnLayout {
        id: row
        required property var modelData
        readonly property string key: modelData.key
        readonly property string label: modelData.label
        readonly property bool own: page.apple.surfaces[key] >= 0
        readonly property int percent: Math.round(Appearance.glass[key].transparency * 100)
        // A tinted or a clear menu bar has no glass
        readonly property bool noGlass: key === "menuBar" && !Config.options.bar.vertical && page.apple.menuBarStyle !== "glass"
        enabled: !page.locked && !noGlass
        Layout.fillWidth: true
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 4
            Layout.minimumHeight: Appearance.sizes.controlHeight
            spacing: 10
            opacity: row.enabled ? 1 : 0.4

            OptionalMaterialSymbol {
                icon: row.modelData.icon
            }
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: row.label
                color: Appearance.colors.colOnSecondaryContainer
            }
            StyledSlider {
                Layout.fillWidth: false
                Layout.preferredWidth: 180
                configuration: StyledSlider.Configuration.XS
                stopIndicatorValues: []
                from: 0
                to: Math.round(Appearance.glass[row.key].limit * 100)
                stepSize: 1
                snapMode: Slider.SnapAlways
                highlightColor: row.own ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                tooltipContent: `${Math.round(value)}%`
                value: row.percent
                Accessible.name: row.label
                onMoved: page.apple.surfaces[row.key] = Math.round(value) // Only the user causes this
                onPressedChanged: if (!pressed) value = Qt.binding(() => row.percent)
            }
            StyledText {
                Layout.preferredWidth: 88
                horizontalAlignment: Text.AlignRight
                text: row.own ? `${row.percent}%` : Translation.tr("Overall level")
                color: Appearance.colors.colSubtext
            }
            RippleButton {
                id: resetButton
                enabled: row.own
                opacity: row.own ? 1 : 0 // Keeps its place, so the sliders stay in line
                implicitWidth: 24
                implicitHeight: 24
                padding: 0
                buttonRadius: 12
                Accessible.name: `${row.label}: ${Translation.tr("Use overall level")}`
                onClicked: page.apple.surfaces[row.key] = -1
                contentItem: MaterialSymbol {
                    horizontalAlignment: Text.AlignHCenter
                    text: "undo"
                    iconSize: Appearance.font.pixelSize.large
                    color: Appearance.colors.colSubtext
                }
                StyledToolTip {
                    text: Translation.tr("Use overall level")
                }
            }
        }
        SettingsNote {
            Layout.leftMargin: 36
            text: row.noGlass ? Translation.tr("Works with the “%1” background, chosen on the page “%2”").arg(Translation.tr("Frosted glass")).arg(Translation.tr("Menu bar")) : row.modelData.note ?? ""
        }
    }

    ContentSection {
        icon: "blur_on"
        title: Translation.tr("Overall transparency")

        SettingsChoice {
            // search: скло панелі glass transparency opacity
            title: Translation.tr("Glass")
            note: page.apple.increaseContrast && !page.solid ? page.locked : ""
            currentValue: page.apple.glass
            onSelected: newValue => {
                if (newValue === "custom") page.apple.glassLevel = Math.round(Appearance.glassTransparency * 100); // Goes on from what is seen now
                page.apple.glass = newValue;
            }
            options: [
                { displayName: Translation.tr("Transparent"), value: "clear" },
                { displayName: Translation.tr("Regular"), value: "regular" },
                { displayName: Translation.tr("Custom"), value: "custom" },
                { displayName: Translation.tr("No transparency"), value: "solid" }
            ]
        }
        SettingsOption {
            // search: заломлення переливання лінза рідке скло liquid glass refraction lens simple
            enabled: !page.solid && !page.apple.increaseContrast
            icon: "water_drop"
            label: Translation.tr("Liquid glass")
            note: enabled ? Translation.tr("Edges of panels and buttons bend the background and shimmer. When off, glass is simpler: only blur.") : page.locked
            value: page.apple.refraction
            onEdited: newValue => page.apple.refraction = newValue
        }
        SettingsSlider {
            // search: рівень level percent
            enabled: !page.locked
            icon: "opacity"
            label: Translation.tr("Transparency level")
            note: Translation.tr("For all panels without a level of their own")
            from: 0
            to: Math.round(Appearance.maxGlassTransparency * 100)
            value: Math.round(Appearance.glassTransparency * 100)
            onEdited: newValue => {
                page.apple.glassLevel = newValue;
                page.apple.glass = "custom";
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 10
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: page.allCommon ? Translation.tr("All panels use the overall level") : Translation.tr("Some panels have a level of their own")
                color: Appearance.colors.colSubtext
            }
            DialogButton {
                enabled: !page.allCommon
                buttonText: Translation.tr("Use overall for all")
                onClicked: page.surfaceKeys.forEach(key => page.apple.surfaces[key] = -1)
            }
        }
    }

    ContentSection {
        icon: "toolbar"
        title: Translation.tr("Menu bar, Dock and notifications")

        Repeater {
            model: [
                { key: "menuBar", icon: "toolbar", label: Translation.tr("Menu bar") },
                { key: "dock", icon: "call_to_action", label: "Dock", note: Translation.tr("Including window previews") },
                { key: "barPopups", icon: "expand_circle_down", label: Translation.tr("Menu bar menus and pop-ups") },
                { key: "notifications", icon: "notifications", label: Translation.tr("Notifications") },
                { key: "osd", icon: "volume_up", label: Translation.tr("Volume and brightness") }
            ]
            SurfaceRow {}
        }
    }

    ContentSection {
        icon: "side_navigation"
        title: Translation.tr("Panels")

        Repeater {
            model: [
                { key: "leftSidebar", icon: "left_panel_open", label: Translation.tr("Left sidebar") },
                { key: "rightSidebar", icon: "right_panel_open", label: Translation.tr("Right sidebar") },
                { key: "search", icon: "search", label: Translation.tr("Search and overview") },
                { key: "mediaControls", icon: "music_note", label: Translation.tr("Media controls") },
                { key: "wallpaperSelector", icon: "wallpaper", label: Translation.tr("Wallpaper picker") },
                { key: "session", icon: "power_settings_new", label: Translation.tr("Power screen") }
            ]
            SurfaceRow {}
        }
    }

    ContentSection {
        icon: "widgets"
        title: Translation.tr("Other")

        Repeater {
            model: [
                { key: "cheatsheet", icon: "keyboard_command_key", label: Translation.tr("Keyboard shortcuts cheat sheet") },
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
                { key: "qtApps", icon: "folder", label: Translation.tr("KDE apps"), note: Translation.tr("Background of Dolphin and other KDE apps. Open windows may need a restart.") }
            ]
            SurfaceRow {}
        }
        SettingsSlider {
            // search: прозорість вікон active window opacity
            icon: "select_window"
            label: Translation.tr("Active window")
            note: Translation.tr("All apps, including their text. Full-screen windows stay opaque.")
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
            enabled: !page.solid && !opaque
            icon: "blur_on"
            label: Translation.tr("Blur behind windows")
            note: page.solid ? Translation.tr("Blur is off when there is no transparency") : opaque ? Translation.tr("Works when windows are translucent") : Translation.tr("Text is easier to read, the graphics card works harder")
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
            note: themed ? "" : Translation.tr("First turn on terminal colors on the page “%1”").arg(Translation.tr("Advanced"))
            from: 0
            to: 60
            stepSize: 5
            value: 100 - page.terminal.opacity
            onEdited: newValue => page.terminal.opacity = 100 - newValue
        }
        SettingsOption {
            // search: terminal liquid glass refraction заломлення рідке скло
            readonly property bool opaque: page.terminal.opacity >= 100
            readonly property bool off: !page.apple.refraction || page.solid || page.apple.increaseContrast
            enabled: !opaque && !off
            icon: "water_drop"
            label: Translation.tr("Liquid glass in the terminal")
            note: opaque ? Translation.tr("Works when the terminal is translucent") : off ? Translation.tr("First turn on “%1” above").arg(Translation.tr("Liquid glass")) : ""
            value: page.terminal.refraction
            onEdited: newValue => page.terminal.refraction = newValue
        }
        SettingsOption {
            // search: terminal blur
            readonly property bool opaque: page.terminal.opacity >= 100
            readonly property bool included: page.terminal.refraction && page.apple.refraction && !page.apple.increaseContrast
            enabled: !opaque && !page.solid && !included
            icon: "blur_on"
            label: Translation.tr("Blur behind the terminal")
            note: opaque ? Translation.tr("Works when the terminal is translucent") : page.solid ? Translation.tr("Blur is off when there is no transparency") : included ? Translation.tr("Liquid glass already includes blur") : ""
            value: page.terminal.blur
            onEdited: newValue => page.terminal.blur = newValue
        }
    }

    ContentSection {
        icon: "blur_circular"
        title: Translation.tr("Blur")

        SettingsChoice {
            // search: blur quality продуктивність
            enabled: !page.solid
            title: Translation.tr("Blur quality")
            note: page.solid ? Translation.tr("Blur is off when there is no transparency") : Translation.tr("Lower quality means less work for the graphics card")
            currentValue: page.apple.blur
            onSelected: newValue => page.apple.blur = newValue
            options: [
                { displayName: Translation.tr("Economical"), value: "light" },
                { displayName: Translation.tr("Moderate"), value: "balanced" },
                { displayName: Translation.tr("Rich"), value: "rich" }
            ]
        }
        SettingsSlider {
            // search: радіус blur size strength
            enabled: !page.solid
            icon: "blur_on"
            label: Translation.tr("Blur strength")
            note: page.apple.refraction && !page.solid ? Translation.tr("Also sets how strongly liquid glass bends the background") : ""
            from: 25
            to: 200
            stepSize: 5
            value: page.apple.blurStrength
            onEdited: newValue => page.apple.blurStrength = newValue
        }
        SettingsSlider {
            // search: колір vibrancy saturation
            enabled: !page.solid
            icon: "palette"
            label: Translation.tr("Color vibrancy behind glass")
            value: page.apple.blurVibrancy
            onEdited: newValue => page.apple.blurVibrancy = newValue
        }
        SettingsSlider {
            // search: шум noise grain
            enabled: !page.solid
            icon: "grain"
            label: Translation.tr("Grain")
            note: Translation.tr("Light noise that hides bands in smooth gradients")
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
            note: enabled ? "" : Translation.tr("With increased contrast, clear borders replace it")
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
            enabled: page.apple.shadows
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
