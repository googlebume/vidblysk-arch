pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true

    readonly property var dock: Config.options.dock
    readonly property string disabledNote: dock.enable ? "" : Translation.tr("Turn on the Dock first")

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
            // search: закріпити не ховати pin autohide
            enabled: page.dock.enable
            icon: "keep"
            label: Translation.tr("Always on screen")
            note: page.disabledNote
            value: page.dock.pinnedOnStartup
            onEdited: newValue => page.dock.pinnedOnStartup = newValue
        }
        SettingsOption {
            // search: ховати автоматично hover reveal autohide
            enabled: page.dock.enable && !page.dock.pinnedOnStartup
            icon: "highlight_mouse_cursor"
            label: Translation.tr("Show when the pointer is at the screen edge")
            note: !page.dock.enable ? page.disabledNote : enabled ? Translation.tr("When off, the Dock only shows while no window is active") : Translation.tr("The Dock is always on screen anyway")
            value: page.dock.hoverToReveal
            onEdited: newValue => page.dock.hoverToReveal = newValue
        }
        SettingsSlider {
            // search: чутливість зона краю hover region
            enabled: page.dock.enable && !page.dock.pinnedOnStartup && page.dock.hoverToReveal
            icon: "border_bottom"
            label: Translation.tr("Edge area height")
            from: 1
            to: 30
            format: v => Translation.tr("%1 px").arg(Math.round(v))
            value: page.dock.hoverRegionHeight
            onEdited: newValue => page.dock.hoverRegionHeight = newValue
        }
    }

    ContentSection {
        icon: "straighten"
        title: Translation.tr("Look")

        SettingsSlider {
            // search: висота size height
            enabled: page.dock.enable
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
            // search: лупа magnification
            enabled: page.dock.enable && !Appearance.reduceMotion
            icon: "zoom_in"
            label: Translation.tr("Magnification")
            note: !page.dock.enable ? page.disabledNote : enabled ? "" : Translation.tr("Off because “Reduce motion” is on")
            value: Config.options.appearance.apple.dockMagnification
            onEdited: newValue => Config.options.appearance.apple.dockMagnification = newValue
        }
        SettingsSlider {
            // search: попередній перегляд вікон затримка швидкість preview hover delay
            enabled: page.dock.enable
            icon: "preview"
            label: Translation.tr("Delay before app windows show")
            note: page.dock.enable ? Translation.tr("How long to keep the pointer over an icon") : page.disabledNote
            from: 0
            to: 1000
            stepSize: 50
            format: v => v < 1 ? Translation.tr("Instant") : Translation.tr("%1 ms").arg(Math.round(v))
            value: page.dock.previewDelay
            onEdited: newValue => page.dock.previewDelay = newValue
        }
    }

    ContentSection {
        icon: "push_pin"
        title: Translation.tr("Pinned apps")

        component IconButton: RippleButton {
            id: iconButton
            required property string symbol
            required property string name
            implicitWidth: Appearance.sizes.controlHeight
            implicitHeight: Appearance.sizes.controlHeight
            buttonRadius: height / 2
            opacity: enabled ? 1 : 0.4
            Accessible.name: name
            contentItem: MaterialSymbol {
                text: iconButton.symbol
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                iconSize: Appearance.font.pixelSize.larger
                color: Appearance.colors.colOnLayer1
            }
            StyledToolTip {
                text: iconButton.name
            }
        }

        SettingsNote {
            visible: page.dock.pinnedApps.length === 0
            text: Translation.tr("Nothing here yet. The Dock only shows open apps")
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
                IconButton {
                    enabled: row.index > 0
                    symbol: "keyboard_arrow_up"
                    name: Translation.tr("Move left in the Dock")
                    onClicked: row.move(-1)
                }
                IconButton {
                    enabled: row.index < page.dock.pinnedApps.length - 1
                    symbol: "keyboard_arrow_down"
                    name: Translation.tr("Move right in the Dock")
                    onClicked: row.move(1)
                }
                IconButton {
                    symbol: "close"
                    name: Translation.tr("Unpin from the Dock")
                    onClicked: page.dock.pinnedApps = page.dock.pinnedApps.filter(id => id !== row.modelData)
                }
            }
        }
        SettingsPicker {
            // search: закріпити програму pin app
            title: Translation.tr("Add an app")
            note: Translation.tr("You can also right-click an open app in the Dock to pin it")
            placeholder: Translation.tr("Choose…")
            readonly property var pinned: page.dock.pinnedApps.map(id => id.toLowerCase())
            options: AppSearch.list.filter(app => !app.noDisplay && !pinned.includes(app.id.toLowerCase()))
                .map(app => ({ displayName: app.name, value: app.id })).sort((a, b) => a.displayName.localeCompare(b.displayName))
            onSelected: newValue => page.dock.pinnedApps = [...page.dock.pinnedApps, newValue]
        }
    }
}
