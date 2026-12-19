import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// The shell applies its part by itself, Hyprland's part goes through ~/.config/hypr/custom/apple.lua (shell.qml reloads it).
ContentPage {
    id: page
    forceWidth: true

    readonly property var apple: Config.options.appearance.apple
    readonly property var motion: apple.motion
    readonly property bool moves: motion.animations && !apple.reduceMotion
    readonly property bool windowsMove: moves && motion.windowAnimations
    readonly property string whyNot: !motion.animations ? Translation.tr("All animations are off") : apple.reduceMotion ? Translation.tr("Motion is reduced") : ""

    ContentSection {
        icon: "animation"
        title: Translation.tr("Overall")

        SettingsOption {
            // search: рух вимкнути animations disable
            icon: "animation"
            label: Translation.tr("Animations")
            note: page.motion.animations ? "" : Translation.tr("Panels and windows appear and disappear instantly")
            value: page.motion.animations
            onEdited: newValue => page.motion.animations = newValue
        }
        SettingsOption {
            // search: доступність заколисування нудота accessibility reduce motion
            enabled: page.motion.animations
            icon: "accessibility_new"
            label: Translation.tr("Reduce motion")
            note: Translation.tr("A short fade replaces movement and bounce")
            value: page.apple.reduceMotion
            onEdited: newValue => page.apple.reduceMotion = newValue
        }
    }

    ContentSection {
        icon: "dashboard"
        title: Translation.tr("Panels and controls")

        SettingsSlider {
            // search: тривалість повільно speed duration
            enabled: page.moves
            icon: "speed"
            label: Translation.tr("Animation speed")
            note: page.whyNot || Translation.tr("Menus, switches, cards and everything else inside panels")
            from: 50
            to: 200
            stepSize: 10
            value: page.motion.shellSpeed
            onEdited: newValue => page.motion.shellSpeed = newValue
        }
        SettingsOption {
            // search: відскок рідке скло bounce liquid press
            enabled: page.moves
            icon: "touch_app"
            label: Translation.tr("Springy buttons")
            note: Translation.tr("A pressed button stretches after the pointer and lights up")
            value: page.motion.liquidPress
            onEdited: newValue => page.motion.liquidPress = newValue
        }
        SettingsSlider {
            // search: скрол плавно коліщатко smooth scroll
            readonly property bool own: Config.options.interactions.scrolling.fasterTouchpadScroll
            enabled: page.moves && own
            icon: "swipe_vertical"
            label: Translation.tr("Scroll smoothness")
            note: page.whyNot || (own ? Translation.tr("Higher values let the page glide longer after a wheel step") : Translation.tr("Works when “%1” is on, page “%2”").arg(Translation.tr("Separate speed in panels")).arg(Translation.tr("Mouse")))
            from: 0
            to: 500
            stepSize: 50
            format: v => v < 1 ? Translation.tr("Instant") : Translation.tr("%1 ms").arg(Math.round(v))
            value: page.motion.scrollDuration
            onEdited: newValue => page.motion.scrollDuration = newValue
        }
        SettingsLink {
            // search: док magnification
            icon: "zoom_in"
            label: Translation.tr("Dock magnification")
            page: "dock"
            target: Translation.tr("Magnification")
        }
    }

    ContentSection {
        icon: "select_window"
        title: Translation.tr("Windows and workspaces")

        SettingsOption {
            // search: window animations hyprland
            enabled: page.moves
            icon: "select_window"
            label: Translation.tr("Window animations")
            note: page.whyNot || Translation.tr("Also applies to panels appearing and switching workspaces")
            value: page.motion.windowAnimations
            onEdited: newValue => page.motion.windowAnimations = newValue
        }
        SettingsSlider {
            // search: тривалість window speed
            enabled: page.windowsMove
            icon: "speed"
            label: Translation.tr("Window animation speed")
            from: 50
            to: 200
            stepSize: 10
            value: page.motion.windowSpeed
            onCommitted: newValue => page.motion.windowSpeed = newValue
        }
        SettingsChoice {
            // search: закриття вікна стиль open close popin
            enabled: page.windowsMove
            title: Translation.tr("Opening windows")
            currentValue: page.motion.windowStyle
            onSelected: newValue => page.motion.windowStyle = newValue
            options: [
                { displayName: Translation.tr("Zoom"), value: "popin" },
                { displayName: Translation.tr("Slide"), value: "slide" },
                { displayName: Translation.tr("Fade"), value: "fade" }
            ]
        }
        SettingsPicker {
            // search: воркспейси стиль workspace switch style
            enabled: page.windowsMove
            title: Translation.tr("Switching workspaces")
            currentValue: page.motion.workspaceStyle
            onSelected: newValue => page.motion.workspaceStyle = newValue
            options: [
                { displayName: Translation.tr("Slide sideways"), value: "slide" },
                { displayName: Translation.tr("Slide up and down"), value: "slidevert" },
                { displayName: Translation.tr("Slide sideways and fade"), value: "slidefade" },
                { displayName: Translation.tr("Slide up and down and fade"), value: "slidefadevert" },
                { displayName: Translation.tr("Fade"), value: "fade" }
            ]
        }
        SettingsChoice {
            // search: бічні панелі сповіщення стиль layer panel style
            enabled: page.windowsMove
            title: Translation.tr("Opening panels")
            note: page.motion.panelStyle === "auto" ? Translation.tr("Each panel has its own: sidebars slide from the edge, menus zoom in") : ""
            currentValue: page.motion.panelStyle
            onSelected: newValue => page.motion.panelStyle = newValue
            options: [
                { displayName: Translation.tr("By panel"), value: "auto" },
                { displayName: Translation.tr("Zoom"), value: "popin" },
                { displayName: Translation.tr("Slide"), value: "slide" },
                { displayName: Translation.tr("Fade"), value: "fade" }
            ]
        }
        SettingsOption {
            // search: розмір resize
            enabled: page.windowsMove
            icon: "open_in_full"
            label: Translation.tr("Smooth window resizing")
            note: Translation.tr("When off, the window edge follows the pointer exactly")
            value: resizes.value
            onEdited: newValue => resizes.set(newValue)
        }
        SettingsOption {
            // search: пересування drag
            enabled: page.windowsMove
            icon: "drag_pan"
            label: Translation.tr("Smooth window dragging")
            note: Translation.tr("The window trails the pointer a little")
            value: drags.value
            onEdited: newValue => drags.set(newValue)
        }
    }

    HyprOption {
        id: resizes
        key: "misc:animate_manual_resizes"
        fallback: false
    }
    HyprOption {
        id: drags
        key: "misc:animate_mouse_windowdragging"
        fallback: false
    }
}
