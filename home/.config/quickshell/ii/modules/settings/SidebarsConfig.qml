import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true

    readonly property var sidebar: Config.options.sidebar
    readonly property var corner: sidebar.cornerOpen
    readonly property bool cornersDrawn: Config.options.appearance.fakeScreenRounding !== 0 // ScreenCorners has both

    ContentSection {
        icon: "right_panel_open"
        title: Translation.tr("Right sidebar")

        SettingsChoice {
            // search: перемикачі центр керування quick toggles android classic
            title: Translation.tr("Quick settings")
            note: page.sidebar.quickToggles.style === "android" ? Translation.tr("To change the tiles, use the pencil button in the sidebar") : ""
            currentValue: page.sidebar.quickToggles.style
            onSelected: newValue => page.sidebar.quickToggles.style = newValue
            options: [
                { displayName: Translation.tr("Row of buttons"), icon: "password_2", value: "classic" },
                { displayName: Translation.tr("Tiles"), icon: "action_key", value: "android" }
            ]
        }
        SettingsNumber {
            // search: стовпці колонки columns
            shown: page.sidebar.quickToggles.style === "android"
            icon: "splitscreen_left"
            label: Translation.tr("Tiles in a row")
            from: 1
            to: 8
            value: page.sidebar.quickToggles.android.columns
            onEdited: newValue => page.sidebar.quickToggles.android.columns = newValue
        }
        SettingsOption {
            // search: слайдери quick sliders
            icon: "tune"
            label: Translation.tr("Show sliders")
            value: page.sidebar.quickSliders.enable
            onEdited: newValue => page.sidebar.quickSliders.enable = newValue
        }
        Repeater {
            model: [
                { key: "showBrightness", icon: "brightness_6", label: Translation.tr("Brightness slider") },
                { key: "showVolume", icon: "volume_up", label: Translation.tr("Volume slider") },
                { key: "showMic", icon: "mic", label: Translation.tr("Microphone slider") }
            ]
            SettingsOption {
                required property var modelData
                shown: page.sidebar.quickSliders.enable
                icon: modelData.icon
                label: modelData.label
                value: page.sidebar.quickSliders[modelData.key]
                onEdited: newValue => page.sidebar.quickSliders[modelData.key] = newValue
            }
        }
    }

    ContentSection {
        icon: "left_panel_open"
        title: Translation.tr("Left sidebar")

        SettingsOption {
            // search: переклад translate translator
            icon: "translate"
            label: Translation.tr("Translator tab")
            value: page.sidebar.translator.enable
            onEdited: newValue => page.sidebar.translator.enable = newValue
        }
    }

    ContentSection {
        icon: "rounded_corner"
        title: Translation.tr("Screen corners")

        SettingsOption {
            // search: гарячі кути hot corners open
            enabled: page.cornersDrawn
            icon: "rounded_corner"
            label: Translation.tr("Open the sidebars from the screen corners")
            note: enabled ? Translation.tr("The left corner opens the left sidebar. The right corner opens the right sidebar.") : Translation.tr("This does not work when rounded screen corners are off on the page “%1”").arg(Translation.tr("Design"))
            value: page.corner.enable
            onEdited: newValue => page.corner.enable = newValue
        }
        SettingsChoice {
            // search: bottom top corner які which
            shown: page.cornersDrawn && page.corner.enable
            title: Translation.tr("Active corners")
            currentValue: page.corner.bottom
            onSelected: newValue => page.corner.bottom = newValue
            options: [
                { displayName: Translation.tr("Top corners"), value: false },
                { displayName: Translation.tr("Bottom corners"), value: true }
            ]
        }
        SettingsChoice {
            // search: клік hover click
            shown: page.cornersDrawn && page.corner.enable
            title: Translation.tr("Open by")
            currentValue: page.corner.clickless
            onSelected: newValue => page.corner.clickless = newValue
            options: [
                { displayName: Translation.tr("With a click"), value: false },
                { displayName: Translation.tr("By pointing"), value: true }
            ]
        }
        SettingsOption {
            // search: hover corner
            shown: page.cornersDrawn && page.corner.enable && !page.corner.clickless
            icon: "arrow_outward"
            label: Translation.tr("Open without a click at the end of the corner")
            note: Translation.tr("Move the pointer fully into the corner")
            value: page.corner.clicklessCornerEnd
            onEdited: newValue => page.corner.clicklessCornerEnd = newValue
        }
        SettingsNumber {
            // search: vertical offset відступ
            shown: page.cornersDrawn && page.corner.enable && !page.corner.clickless && page.corner.clicklessCornerEnd
            icon: "arrow_cool_down"
            label: Translation.tr("Distance from the edge, px")
            note: Translation.tr("Keeps the sidebar closed when the pointer moves along the top or bottom edge")
            from: 0
            to: 20
            value: page.corner.clicklessCornerVerticalOffset
            onEdited: newValue => page.corner.clicklessCornerVerticalOffset = newValue
        }
        SettingsOption {
            // search: прокручування коліщатко scroll volume brightness
            shown: page.cornersDrawn && page.corner.enable
            icon: "unfold_more_double"
            label: Translation.tr("Volume and brightness with the scroll wheel")
            note: Translation.tr("Turn the wheel in a corner. The left corner changes the brightness, the right corner changes the volume.")
            value: page.corner.valueScroll
            onEdited: newValue => page.corner.valueScroll = newValue
        }
    }

    ContentSection {
        shown: page.cornersDrawn && page.corner.enable
        icon: "crop_free"
        title: Translation.tr("Size of the corner area")

        SettingsSlider {
            // search: region width
            icon: "arrow_range"
            label: Translation.tr("Width")
            from: 1
            to: 300
            format: v => Translation.tr("%1 px").arg(Math.round(v))
            value: page.corner.cornerRegionWidth
            onEdited: newValue => page.corner.cornerRegionWidth = newValue
        }
        SettingsSlider {
            // search: region height
            icon: "height"
            label: Translation.tr("Height")
            note: Translation.tr("You cannot click windows below this area. Do not make it too large.")
            from: 1
            to: 300
            format: v => Translation.tr("%1 px").arg(Math.round(v))
            value: page.corner.cornerRegionHeight
            onEdited: newValue => page.corner.cornerRegionHeight = newValue
        }
        SettingsOption {
            // search: visualize region підсвітити highlight
            icon: "visibility"
            label: Translation.tr("Show the area")
            note: Translation.tr("This helps you to set the size")
            value: page.corner.visualize
            onEdited: newValue => page.corner.visualize = newValue
        }
    }
}
