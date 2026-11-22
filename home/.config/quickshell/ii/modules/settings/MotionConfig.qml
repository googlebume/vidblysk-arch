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
    readonly property string whyNot: apple.reduceMotion ? Translation.tr("The motion is reduced") : ""

    readonly property var panelStyles: [
        { displayName: Translation.tr("The same as for all panels"), value: "general" },
        { displayName: Translation.tr("Its own"), value: "auto" },
        { displayName: Translation.tr("Zoom"), value: "popin" },
        { displayName: Translation.tr("Slide"), value: "slide" },
        { displayName: Translation.tr("Fade"), value: "fade" },
        { displayName: Translation.tr("Flow"), value: "flow" }
    ]

    ContentSection {
        icon: "animation"
        title: Translation.tr("General")

        SettingsOption {
            // search: рух вимкнути animations disable
            icon: "animation"
            label: Translation.tr("Animations")
            note: page.motion.animations ? "" : Translation.tr("Panels and windows appear and disappear immediately")
            value: page.motion.animations
            onEdited: newValue => page.motion.animations = newValue
        }
    }

    ContentSection {
        icon: "dashboard"
        title: Translation.tr("Panels and controls")

        SettingsLink {
            // search: рух пружини натиск відскок зменшити рух spring press bounce reduce motion
            icon: "tune"
            label: Translation.tr("Speed, springs and press")
            note: page.whyNot || Translation.tr("How panels and buttons move, and “%1”").arg(Translation.tr("Reduce motion"))
            page: "controls"
            target: Translation.tr("Animation speed")
        }
        SettingsSlider {
            // search: скрол плавно коліщатко smooth scroll smoothness
            readonly property bool own: Config.options.interactions.scrolling.fasterTouchpadScroll
            shown: page.motion.animations
            enabled: page.moves && own
            icon: "swipe_vertical"
            label: Translation.tr("Smooth scrolling")
            note: page.whyNot || (own ? Translation.tr("At a higher value, the page moves longer after a wheel step") : Translation.tr("This works when “%1” is on. See the page “%2”.").arg(Translation.tr("Custom speed in panels")).arg(Translation.tr("Mouse")))
            from: 0
            to: 500
            stepSize: 50
            format: v => v < 1 ? Translation.tr("No delay") : Translation.tr("%1 ms").arg(Math.round(v))
            value: page.motion.scrollDuration
            onEdited: newValue => page.motion.scrollDuration = newValue
        }
        SettingsLink {
            // search: док magnification піктограми
            icon: "zoom_in"
            label: Translation.tr("Dock magnification")
            page: "dock"
            target: Translation.tr("Magnification")
        }
    }

    ContentSection {
        shown: page.motion.animations
        icon: "select_window"
        title: Translation.tr("Windows and workspaces")

        SettingsOption {
            // search: window animations hyprland
            enabled: page.moves
            icon: "select_window"
            label: Translation.tr("Window animations")
            note: page.whyNot || Translation.tr("Also for panels and workspaces")
            value: page.motion.windowAnimations
            onEdited: newValue => page.motion.windowAnimations = newValue
        }
        SettingsSlider {
            // search: тривалість window speed
            shown: page.windowsMove
            icon: "speed"
            label: Translation.tr("Window animation speed")
            from: 50
            to: 200
            stepSize: 10
            value: page.motion.windowSpeed
            onCommitted: newValue => page.motion.windowSpeed = newValue
        }
        SettingsChoice {
            // search: закриття вікна стиль open close popin відкриття opening
            shown: page.windowsMove
            title: Translation.tr("Style of new windows")
            note: page.motion.windowStyle === "flow" ? Translation.tr("The window grows from a small drop and swings into place") : ""
            currentValue: page.motion.windowStyle
            onSelected: newValue => page.motion.windowStyle = newValue
            options: [
                { displayName: Translation.tr("Zoom"), value: "popin" },
                { displayName: Translation.tr("Slide"), value: "slide" },
                { displayName: Translation.tr("Fade"), value: "fade" },
                { displayName: Translation.tr("Flow"), value: "flow" }
            ]
        }
        SettingsPicker {
            // search: воркспейси стиль workspace switch style перемикання столи switching
            shown: page.windowsMove
            title: Translation.tr("Change of workspaces")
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
            shown: page.windowsMove
            title: Translation.tr("Style of panels")
            note: page.motion.panelStyle === "auto" ? Translation.tr("Each panel has its own style. Sidebars slide from the edge, menus grow.") : page.motion.panelStyle === "flow" ? Translation.tr("A drop of glass comes out of the button and becomes the panel, as in menus") : ""
            currentValue: page.motion.panelStyle
            onSelected: newValue => page.motion.panelStyle = newValue
            options: [
                { displayName: Translation.tr("Different for each panel"), value: "auto" },
                { displayName: Translation.tr("Zoom"), value: "popin" },
                { displayName: Translation.tr("Slide"), value: "slide" },
                { displayName: Translation.tr("Fade"), value: "fade" },
                { displayName: Translation.tr("Flow"), value: "flow" }
            ]
        }
        SettingsOption {
            // search: розмір resize
            shown: page.windowsMove
            icon: "open_in_full"
            label: Translation.tr("Smooth window resizing")
            note: Translation.tr("When this is off, the window edge follows the pointer exactly")
            value: resizes.value
            onEdited: newValue => resizes.set(newValue)
        }
        SettingsOption {
            // search: пересування drag перетягування dragging
            shown: page.windowsMove
            icon: "drag_pan"
            label: Translation.tr("Smooth window movement")
            note: Translation.tr("The window follows the pointer with a small delay")
            value: drags.value
            onEdited: newValue => drags.set(newValue)
        }
    }

    ContentSection {
        shown: page.windowsMove
        icon: "bubble_chart"
        title: Translation.tr("Style for each type of panel")

        Repeater {
            // search: випливання крапля стиль поява окремо flow drop style appear
            model: [
                { key: "sidebarStyle", label: Translation.tr("Sidebars") },
                { key: "playerStyle", label: Translation.tr("Player") },
                { key: "popupStyle", label: Translation.tr("Popups of the menu bar") },
                { key: "dialogStyle", few: true, label: Translation.tr("Dialogs") },
                { key: "notificationStyle", label: Translation.tr("Notifications") },
                { key: "osdStyle", label: Translation.tr("Volume and brightness") },
                { key: "searchStyle", label: Translation.tr("Search and overview") },
                { key: "previewStyle", few: true, label: Translation.tr("Window previews of the Dock") },
                { key: "sheetStyle", label: Translation.tr("Wallpapers and keyboard shortcuts") },
                { key: "keyboardStyle", label: Translation.tr("On-screen keyboard") },
                { key: "screenStyle", label: Translation.tr("App grid and session screen") }
            ]
            SettingsPicker {
                required property var modelData
                title: modelData.label
                currentValue: page.motion[modelData.key]
                onSelected: newValue => page.motion[modelData.key] = newValue
                options: page.panelStyles.filter(style => !modelData.few || ["general", "auto", "flow"].includes(style.value)) // The shell draws these, Hyprland has no part in them
            }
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
