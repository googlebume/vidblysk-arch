pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

ContentPage {
    id: page
    forceWidth: true

    readonly property var dock: Config.options.dock
    readonly property var surfaces: Config.options.appearance.apple.surfaces
    readonly property var glass: Appearance.glass.dock
    readonly property string plain: Config.options.appearance.apple.increaseContrast ? Translation.tr("When the contrast is increased, panels are almost opaque")
        : glass.plain ? Translation.tr("The transparency of all panels is off") : ""

    // Every style begins with its own levels. While the page is open, the levels of the others are kept for the way back
    property var kept: ({})
    function setStyle(style: string): void {
        kept[dock.style] = [surfaces.dock, dock.blur];
        const [transparency, blur] = kept[style] ?? [-1, -1];
        dock.style = style;
        surfaces.dock = transparency;
        dock.blur = blur;
    }

    ContentSection {
        icon: "call_to_action"
        title: "Dock"

        SettingsOption {
            // search: панель програм увімкнути enable
            icon: "call_to_action"
            label: Translation.tr("Show the Dock")
            value: page.dock.enable
            onEdited: newValue => page.dock.enable = newValue
        }
        SettingsOption {
            // search: закріпити не ховати pin autohide завжди на екрані always on screen
            shown: page.dock.enable
            icon: "keep"
            label: Translation.tr("Always show")
            value: page.dock.pinnedOnStartup
            onEdited: newValue => page.dock.pinnedOnStartup = newValue
        }
        SettingsOption {
            // search: ховати автоматично hover reveal autohide курсор
            shown: page.dock.enable && !page.dock.pinnedOnStartup
            icon: "highlight_mouse_cursor"
            label: Translation.tr("Show when the pointer is at the screen edge")
            note: Translation.tr("When this is off, the Dock appears only when no window is active")
            value: page.dock.hoverToReveal
            onEdited: newValue => page.dock.hoverToReveal = newValue
        }
        SettingsSlider {
            // search: чутливість зона краю hover region
            shown: page.dock.enable && !page.dock.pinnedOnStartup && page.dock.hoverToReveal
            icon: "border_bottom"
            label: Translation.tr("Height of the edge area")
            note: value < 1 ? Translation.tr("At 0 px, the pointer cannot show the Dock. It appears only when no window is active.") : ""
            from: 0
            to: 45
            format: v => Translation.tr("%1 px").arg(Math.round(v))
            value: page.dock.hoverRegionHeight
            onEdited: newValue => page.dock.hoverRegionHeight = newValue
        }
    }

    ContentSection {
        shown: page.dock.enable
        icon: "blur_on"
        title: Translation.tr("Background of the Dock")

        SettingsChoice {
            // search: стиль тло скло матовий прозорий тонований без тла style background glass
            title: Translation.tr("Look")
            note: page.dock.style === "none" && page.glass.style !== "none" ? Translation.tr("While the contrast is increased, the Dock has a background")
                : page.dock.style === "tinted" ? Translation.tr("The glass has the accent color") : ""
            currentValue: page.dock.style
            onSelected: newValue => page.setStyle(newValue)
            options: [
                { displayName: Translation.tr("Frosted look"), icon: "blur_on", value: "material" },
                { displayName: Translation.tr("Transparent look"), icon: "water_drop", value: "clear" },
                { displayName: Translation.tr("Tinted look"), icon: "palette", value: "tinted" },
                { displayName: Translation.tr("At the edge"), icon: "bottom_panel_open", value: "edge" },
                { displayName: Translation.tr("No background"), icon: "hide_source", value: "none" }
            ]
        }
        SettingsSlider {
            // search: прозорість непрозорість opacity
            shown: page.glass.style !== "none"
            enabled: !page.plain
            icon: "opacity"
            label: Translation.tr("Transparency")
            note: page.plain
            to: Math.round(page.glass.limit * 100)
            value: Math.round(page.glass.transparency * 100)
            resettable: true
            changed: page.surfaces.dock >= 0
            onEdited: newValue => page.surfaces.dock = Math.round(newValue)
            onReset: page.surfaces.dock = -1
        }
        SettingsSlider {
            // search: розмиття blur
            shown: page.glass.style !== "none"
            enabled: page.glass.free
            icon: "blur_on"
            label: Translation.tr("Blur")
            note: page.plain ? "" : !enabled ? Translation.tr("Turn on “%1” on the page “%2” first").arg(Translation.tr("Liquid glass")).arg(Translation.tr("Transparency"))
                : Translation.tr("At 100%, the blur is the same as on the other panels")
            value: page.glass.blur
            resettable: true
            changed: page.dock.blur >= 0
            onEdited: newValue => page.dock.blur = Math.round(newValue)
            onReset: page.dock.blur = -1
        }
    }

    ContentSection {
        shown: page.dock.enable
        icon: "straighten"
        title: Translation.tr("Appearance")

        SettingsSlider {
            // search: висота size height
            icon: "height"
            label: Translation.tr("Size")
            from: 40
            to: 100
            stepSize: 2
            format: v => Translation.tr("%1 px").arg(Math.round(v))
            value: page.dock.height
            onEdited: newValue => page.dock.height = newValue
        }
        SettingsOption {
            // search: лупа magnification піктограми
            enabled: !Appearance.reduceMotion
            icon: "zoom_in"
            label: Translation.tr("Magnification")
            note: enabled ? "" : Translation.tr("Off because “Reduce motion” is on")
            value: Config.options.appearance.apple.dockMagnification
            onEdited: newValue => Config.options.appearance.apple.dockMagnification = newValue
        }
        SettingsSlider {
            // search: попередній перегляд вікон затримка швидкість preview hover delay
            icon: "preview"
            label: Translation.tr("Delay before the windows of an app appear")
            note: Translation.tr("How long to keep the pointer on an icon")
            from: 0
            to: 1000
            stepSize: 50
            format: v => v < 1 ? Translation.tr("No delay") : Translation.tr("%1 ms").arg(Math.round(v))
            value: page.dock.previewDelay
            onEdited: newValue => page.dock.previewDelay = newValue
        }
    }

    ContentSection {
        shown: page.dock.enable
        icon: "push_pin"
        title: Translation.tr("Pinned apps")

        SContentUnavailable {
            visible: page.dock.pinnedApps.length === 0
            Layout.fillWidth: true
            icon: "keep"
            title: Translation.tr("No pinned apps")
            description: Translation.tr("The Dock shows only open apps.")
        }
        Repeater {
            model: page.dock.pinnedApps
            RowLayout {
                id: row
                required property string modelData
                required property int index
                function move(by: int): void {
                    const apps = [...page.dock.pinnedApps];
                    apps.splice(index + by, 0, apps.splice(index, 1)[0]);
                    page.dock.pinnedApps = apps;
                }
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                spacing: 6
                IconImage {
                    implicitSize: 26
                    source: Quickshell.iconPath(AppSearch.guessIcon(row.modelData), "image-missing")
                }
                StyledText {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    // The entries load later than the page, and the lookup alone would not notice
                    text: (AppSearch.list.length > 0 ? DesktopEntries.heuristicLookup(row.modelData)?.name : "") || row.modelData
                    color: Appearance.colors.colOnLayer1
                }
                SettingsAction {
                    enabled: row.index > 0
                    icon: "keyboard_arrow_up"
                    name: Translation.tr("Move left in the Dock")
                    onTriggered: row.move(-1)
                }
                SettingsAction {
                    enabled: row.index < page.dock.pinnedApps.length - 1
                    icon: "keyboard_arrow_down"
                    name: Translation.tr("Move right in the Dock")
                    onTriggered: row.move(1)
                }
                SettingsAction {
                    icon: "close"
                    name: Translation.tr("Unpin from the Dock")
                    intent: "destructive"
                    onTriggered: page.dock.pinnedApps = page.dock.pinnedApps.filter(id => id !== row.modelData)
                }
            }
        }
        SettingsPicker {
            // search: закріпити програму pin app
            title: Translation.tr("Add an app")
            note: Translation.tr("To pin an open app, you can also right-click it in the Dock")
            placeholder: Translation.tr("Select…")
            readonly property var pinned: page.dock.pinnedApps.map(id => id.toLowerCase())
            options: AppSearch.list.filter(app => !app.noDisplay && !pinned.includes(app.id.toLowerCase()))
                .map(app => ({ displayName: app.name, value: app.id })).sort((a, b) => a.displayName.localeCompare(b.displayName))
            onSelected: newValue => page.dock.pinnedApps = [...page.dock.pinnedApps, newValue]
        }
    }
}
