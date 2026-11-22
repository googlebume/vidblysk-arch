import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

ContentPage {
    id: page
    forceWidth: true

    readonly property var overview: Config.options.overview
    readonly property list<string> frameKeys: ["general:gaps_in", "general:gaps_out", "general:border_size"]

    HyprOption { id: gapsIn; key: "general:gaps_in"; fallback: 4 }
    HyprOption { id: gapsOut; key: "general:gaps_out"; fallback: 5 }
    HyprOption { id: borderSize; key: "general:border_size"; fallback: 1 }
    HyprOption { id: layout; key: "general:layout"; fallback: "dwindle" }
    HyprOption { id: forceSplit; key: "dwindle:force_split"; fallback: 0 }
    HyprOption { id: preserveSplit; key: "dwindle:preserve_split"; fallback: true }
    HyprOption { id: orientation; key: "master:orientation"; fallback: "left" }
    HyprOption { id: masterSize; key: "master:mfact"; fallback: 0.55 }
    HyprOption { id: newStatus; key: "master:new_status"; fallback: "slave" }
    HyprOption { id: columnWidth; key: "scrolling:column_width"; fallback: 0.5 }
    HyprOption { id: snap; key: "general:snap:enabled"; fallback: true }
    HyprOption { id: resizeOnBorder; key: "general:resize_on_border"; fallback: true }
    HyprOption { id: focusOnActivate; key: "misc:focus_on_activate"; fallback: false }
    HyprOption { id: swallow; key: "misc:enable_swallow"; fallback: false }

    // Hyprland answers with four sides, "4 4 4 4"
    function gap(value: var): int {
        return parseInt(`${value}`) || 0;
    }

    ContentSection {
        icon: "select_window"
        title: Translation.tr("Gaps and borders")

        SettingsSlider {
            // search: проміжок gaps in
            icon: "splitscreen_vertical_add"
            label: Translation.tr("Between windows")
            from: 0
            to: 30
            format: v => Translation.tr("%1 px").arg(Math.round(v))
            value: page.gap(gapsIn.value)
            onEdited: newValue => gapsIn.set(newValue)
        }
        SettingsSlider {
            // search: проміжок gaps out край
            icon: "fullscreen_exit"
            label: Translation.tr("From screen edges")
            from: 0
            to: 60
            format: v => Translation.tr("%1 px").arg(Math.round(v))
            value: page.gap(gapsOut.value)
            onEdited: newValue => gapsOut.set(newValue)
        }
        SettingsSlider {
            // search: border size
            icon: "border_style"
            label: Translation.tr("Border thickness")
            from: 0
            to: 8
            format: v => Translation.tr("%1 px").arg(Math.round(v))
            value: Number(borderSize.value)
            onEdited: newValue => borderSize.set(newValue)
        }
        SettingsLink {
            // search: радіус заокруглення кути rounding corners
            icon: "rounded_corner"
            label: Translation.tr("Corner rounding")
            page: "controls"
            target: Translation.tr("Corners of windows")
        }
        RowLayout {
            id: ownRow
            readonly property Reveal reveal: Reveal { row: ownRow; shown: gapsIn.chosen || gapsOut.chosen || borderSize.chosen }
            Layout.rightMargin: 8
            Item {
                Layout.fillWidth: true
            }
            SButton {
                text: Translation.tr("Restore defaults")
                onTriggered: HyprSettings.reset(page.frameKeys)
            }
        }
    }

    ContentSection {
        icon: "dashboard"
        title: Translation.tr("Window layout")

        SettingsChoice {
            // search: тайлінг розташування layout tiling dwindle master scrolling monocle
            title: Translation.tr("How to arrange windows")
            note: ({
                dwindle: Translation.tr("A new window takes half of the space of the active window"),
                master: Translation.tr("One main window. The other windows are in a stack at its side."),
                scrolling: Translation.tr("Windows are columns in a long row that scrolls"),
                monocle: Translation.tr("Each window fills the screen. You see only the active window.")
            })[layout.value] ?? ""
            currentValue: layout.value
            onSelected: newValue => layout.set(newValue)
            options: [
                { displayName: Translation.tr("Split"), value: "dwindle" },
                { displayName: Translation.tr("Main and stack"), value: "master" },
                { displayName: Translation.tr("Row"), value: "scrolling" },
                { displayName: Translation.tr("One at a time"), value: "monocle" }
            ]
        }
        SettingsChoice {
            // search: force split new window курсор
            shown: layout.value === "dwindle"
            title: Translation.tr("Position of a new window")
            currentValue: forceSplit.value
            onSelected: newValue => forceSplit.set(newValue)
            options: [
                { displayName: Translation.tr("At the pointer"), value: 0 },
                { displayName: Translation.tr("Left or top"), value: 1 },
                { displayName: Translation.tr("Right or bottom"), value: 2 }
            ]
        }
        SettingsOption {
            // search: preserve split
            shown: layout.value === "dwindle"
            icon: "splitscreen"
            label: Translation.tr("Keep the split direction")
            note: Translation.tr("When this is off, the direction changes with the size of the windows")
            value: preserveSplit.value
            onEdited: newValue => preserveSplit.set(newValue)
        }
        SettingsChoice {
            // search: master orientation
            shown: layout.value === "master"
            title: Translation.tr("Position of the main window")
            currentValue: orientation.value
            onSelected: newValue => orientation.set(newValue)
            options: [
                { displayName: Translation.tr("On the left"), value: "left" },
                { displayName: Translation.tr("On the right"), value: "right" },
                { displayName: Translation.tr("At the top"), value: "top" },
                { displayName: Translation.tr("At the bottom"), value: "bottom" },
                { displayName: Translation.tr("In the center"), value: "center" }
            ]
        }
        SettingsSlider {
            // search: master mfact size
            shown: layout.value === "master"
            icon: "width"
            label: Translation.tr("Size of the main window")
            from: 30
            to: 80
            value: masterSize.value * 100
            onEdited: newValue => masterSize.set(newValue / 100)
        }
        SettingsOption {
            // search: master new window status
            shown: layout.value === "master"
            icon: "open_in_new"
            label: Translation.tr("A new window becomes the main window")
            value: newStatus.value === "master"
            onEdited: newValue => newStatus.set(newValue ? "master" : "slave")
        }
        SettingsSlider {
            // search: scrolling column width
            shown: layout.value === "scrolling"
            icon: "width"
            label: Translation.tr("Column width")
            from: 20
            to: 100
            stepSize: 5
            value: columnWidth.value * 100
            onEdited: newValue => columnWidth.set(newValue / 100)
        }
    }

    ContentSection {
        icon: "close"
        title: Translation.tr("Window buttons")

        SettingsOption {
            // search: світлофор кнопки закрити згорнути розгорнути traffic lights titlebar close minimize zoom Dolphin
            icon: "folder"
            label: Translation.tr("In windows of system apps")
            note: Translation.tr("Settings, Dolphin, Ark and file dialogs")
            value: Config.options.windows.showTitlebar
            onEdited: newValue => Config.options.windows.showTitlebar = newValue
        }
        SettingsOption {
            // search: світлофор кнопки закрити згорнути розгорнути traffic lights close minimize zoom menu bar
            icon: "toolbar"
            enabled: !Config.options.bar.vertical
            label: Translation.tr("In the menu bar for other apps")
            note: enabled ? Translation.tr("They control the active window") : Translation.tr("This works when the bar is at the top or bottom of the screen")
            value: Config.options.windows.menuBarControls
            onEdited: newValue => Config.options.windows.menuBarControls = newValue
        }
    }

    ContentSection {
        icon: "ads_click"
        title: Translation.tr("Window behavior")

        SettingsOption {
            // search: resize border миша потягнувши resize
            icon: "aspect_ratio"
            label: Translation.tr("Drag the edge to change the size")
            value: resizeOnBorder.value
            onEdited: newValue => resizeOnBorder.set(newValue)
        }
        SettingsOption {
            // search: магніт прилипання snapping snap floating прилипання snap
            icon: "align_justify_stretch"
            label: Translation.tr("Align floating windows")
            note: Translation.tr("A window that you drag aligns with the edges of the screen and other windows")
            value: snap.value
            onEdited: newValue => snap.set(newValue)
        }
        SettingsOption {
            // search: фокус увага focus on activate просить asks
            icon: "center_focus_strong"
            label: Translation.tr("Go to a window that needs attention")
            note: Translation.tr("Apps can move you to their workspace")
            value: focusOnActivate.value
            onEdited: newValue => focusOnActivate.set(newValue)
        }
        SettingsOption {
            // search: swallow термінал kitty
            icon: "terminal"
            label: Translation.tr("Hide the terminal behind an app that it starts")
            note: Translation.tr("The terminal appears again when you close the app")
            value: swallow.value
            onEdited: newValue => swallow.set(newValue)
        }
    }

    ContentSection {
        icon: "overview_key"
        title: Translation.tr("Workspace overview")

        SettingsOption {
            // search: overview enable мініатюри
            icon: "overview_key"
            label: Translation.tr("Show the overview")
            note: Translation.tr("Small images of the workspaces below the search field. The Super key opens them.")
            value: page.overview.enable
            onEdited: newValue => page.overview.enable = newValue
        }
        SettingsSlider {
            // search: scale масштаб thumbnail
            shown: page.overview.enable
            icon: "loupe"
            label: Translation.tr("Size of the images")
            note: page.overview.scale * page.overview.columns > 0.97 ? Translation.tr("The overview is larger than the screen. Use smaller images or fewer columns.") : ""
            from: 5
            to: 50
            value: page.overview.scale * 100
            onEdited: newValue => page.overview.scale = newValue / 100
        }
        SettingsNumber {
            // search: rows
            shown: page.overview.enable
            icon: "splitscreen_bottom"
            label: Translation.tr("Number of rows")
            from: 1
            to: 20
            value: page.overview.rows
            onEdited: newValue => page.overview.rows = newValue
        }
        SettingsNumber {
            // search: колонок columns
            shown: page.overview.enable
            icon: "splitscreen_right"
            label: Translation.tr("Number of columns")
            from: 1
            to: 20
            value: page.overview.columns
            onEdited: newValue => page.overview.columns = newValue
        }
        SettingsChoice {
            // search: порядок order right left
            shown: page.overview.enable
            title: Translation.tr("Order in a row")
            currentValue: page.overview.orderRightLeft
            onSelected: newValue => page.overview.orderRightLeft = newValue
            options: [
                { displayName: Translation.tr("Left to right"), icon: "arrow_forward", value: false },
                { displayName: Translation.tr("Right to left"), icon: "arrow_back", value: true }
            ]
        }
        SettingsChoice {
            // search: порядок order bottom up
            shown: page.overview.enable
            title: Translation.tr("Order of rows")
            currentValue: page.overview.orderBottomUp
            onSelected: newValue => page.overview.orderBottomUp = newValue
            options: [
                { displayName: Translation.tr("Top to bottom"), icon: "arrow_downward", value: false },
                { displayName: Translation.tr("Bottom to top"), icon: "arrow_upward", value: true }
            ]
        }
        SettingsOption {
            // search: значки center icons піктограми
            shown: page.overview.enable
            icon: "center_focus_strong"
            label: Translation.tr("Large icons in the center of windows")
            note: Translation.tr("When this is off, the icons are small and in the corner")
            value: page.overview.centerIcons
            onEdited: newValue => page.overview.centerIcons = newValue
        }
    }

    ContentSection {
        icon: "workspaces"
        title: Translation.tr("Workspaces")

        SettingsLink {
            // search: workspaces number номери столи
            icon: "toolbar"
            label: Translation.tr("Workspaces in the menu bar")
            note: Translation.tr("Number of workspaces, their numbers and app icons")
            page: "menubar"
            target: Translation.tr("Number of workspaces")
        }
    }
}
