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
            title: Translation.tr("Quick toggles")
            note: page.sidebar.quickToggles.style === "android" ? Translation.tr("Choose and arrange the tiles in the sidebar itself, with the pencil button") : ""
            currentValue: page.sidebar.quickToggles.style
            onSelected: newValue => page.sidebar.quickToggles.style = newValue
            options: [
                { displayName: Translation.tr("Row of buttons"), icon: "password_2", value: "classic" },
                { displayName: Translation.tr("Tiles"), icon: "action_key", value: "android" }
            ]
        }
        SettingsNumber {
            // search: стовпці колонки columns
            enabled: page.sidebar.quickToggles.style === "android"
            icon: "splitscreen_left"
            label: Translation.tr("Tiles per row")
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
                enabled: page.sidebar.quickSliders.enable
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
            label: Translation.tr("Open sidebars from screen corners")
            note: enabled ? Translation.tr("The left corner opens the left sidebar, the right corner opens the right one") : Translation.tr("Doesn't work while rounded screen corners are off on the page “%1”").arg(Translation.tr("Design"))
            value: page.corner.enable
            onEdited: newValue => page.corner.enable = newValue
        }
        SettingsChoice {
            // search: bottom top corner
            enabled: page.cornersDrawn && page.corner.enable
            title: Translation.tr("Which corners")
            currentValue: page.corner.bottom
            onSelected: newValue => page.corner.bottom = newValue
            options: [
                { displayName: Translation.tr("Top corners"), value: false },
                { displayName: Translation.tr("Bottom corners"), value: true }
            ]
        }
        SettingsChoice {
            // search: клік hover click
            enabled: page.cornersDrawn && page.corner.enable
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
            enabled: page.cornersDrawn && page.corner.enable && !page.corner.clickless
            icon: "arrow_outward"
            label: Translation.tr("No click at the very corner")
            note: Translation.tr("Just push the pointer all the way in")
            value: page.corner.clicklessCornerEnd
            onEdited: newValue => page.corner.clicklessCornerEnd = newValue
        }
        SettingsNumber {
            // search: vertical offset
            enabled: page.cornersDrawn && page.corner.enable && !page.corner.clickless && page.corner.clicklessCornerEnd
            icon: "arrow_cool_down"
            label: Translation.tr("Distance from the edge, px")
            note: Translation.tr("Keeps the sidebar closed when the pointer slides along the top or bottom edge")
            from: 0
            to: 20
            value: page.corner.clicklessCornerVerticalOffset
            onEdited: newValue => page.corner.clicklessCornerVerticalOffset = newValue
        }
        SettingsOption {
            // search: прокручування коліщатко scroll volume brightness
            enabled: page.cornersDrawn && page.corner.enable
            icon: "unfold_more_double"
            label: Translation.tr("Volume and brightness with the scroll wheel")
            note: Translation.tr("Scroll over a corner: the left one changes brightness, the right one volume")
            value: page.corner.valueScroll
            onEdited: newValue => page.corner.valueScroll = newValue
        }
    }

    ContentSection {
        icon: "crop_free"
        title: Translation.tr("Size of the corner area")

        SettingsSlider {
            // search: region width
            enabled: page.cornersDrawn && page.corner.enable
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
            enabled: page.cornersDrawn && page.corner.enable
            icon: "height"
            label: Translation.tr("Height")
            note: Translation.tr("You can't click windows under this area, so don't make it too large")
            from: 1
            to: 300
            format: v => Translation.tr("%1 px").arg(Math.round(v))
            value: page.corner.cornerRegionHeight
            onEdited: newValue => page.corner.cornerRegionHeight = newValue
        }
        SettingsOption {
            // search: visualize region
            enabled: page.cornersDrawn && page.corner.enable
            icon: "visibility"
            label: Translation.tr("Highlight the area")
            note: Translation.tr("Handy while you adjust the size")
            value: page.corner.visualize
            onEdited: newValue => page.corner.visualize = newValue
        }
    }
}
