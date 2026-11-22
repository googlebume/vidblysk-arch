import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit
import qs.modules.common.functions

ContentPage {
    id: page
    forceWidth: true

    readonly property var background: Config.options.background
    readonly property var parallax: background.parallax

    Process {
        id: randomWallProc
        property bool failed: false
        function start(name: string): void {
            failed = false;
            command = ["bash", FileUtils.trimFileProtocol(`${Directories.scriptPath}/colors/random/${name}.sh`)];
            running = true;
        }
        onExited: exitCode => failed = exitCode !== 0
    }

    ContentSection {
        icon: "wallpaper"
        title: Translation.tr("Wallpaper")

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 14

            Item { // The size of the picture itself must not reach the layout
                id: preview
                Layout.preferredWidth: Math.max(150, Math.min(270, page.width - 286)) // Of the page: asking the row for its width goes round in circles
                Layout.preferredHeight: 169
                WallpaperPreview {
                    anchors.fill: parent
                    layer.enabled: true
                    layer.effect: OpacityMask {
                        maskSource: Rectangle {
                            width: preview.width
                            height: preview.height
                            radius: Appearance.rounding.small
                        }
                    }
                }
            }

            ColumnLayout {
                spacing: 8
                SButton {
                    // search: змінити картинку фон файл change choose picture
                    Layout.fillWidth: true
                    icon: "wallpaper"
                    text: Translation.tr("Select a file…")
                    onTriggered: Quickshell.execDetached(["bash", "-c", Directories.wallpaperSwitchScriptPath])
                }
                SButton {
                    // search: випадкові аніме random anime konachan
                    Layout.fillWidth: true
                    visible: Config.options.policies.weeb === 1
                    working: randomWallProc.running
                    icon: "ifl"
                    text: Translation.tr("Random from Konachan")
                    onTriggered: randomWallProc.start("random_konachan_wall")
                }
                SettingsNote {
                    text: randomWallProc.running ? Translation.tr("Downloading…")
                        : randomWallProc.failed ? Translation.tr("Cannot download. Make sure that the internet connection works.")
                        : Config.options.policies.weeb === 1 ? Translation.tr("The shell saves random wallpapers to Pictures/Wallpapers") : ""
                }
            }
        }
        SettingsPicker {
            // search: кольори схема palette colors scheme material matugen
            title: Translation.tr("Palette from the wallpaper")
            enabled: Config.options.appearance.wallpaperTheming.enableAppsAndShell // switchwall.sh makes no colors without it
            note: enabled ? Translation.tr("For terminal colors and the “From wallpaper” accent color")
                : Translation.tr("To select a palette, turn on “%1” on the page “%2”").arg(Translation.tr("Use wallpaper colors in apps")).arg(Translation.tr("Advanced"))
            currentValue: Config.options.appearance.palette.type
            onSelected: newValue => {
                Config.options.appearance.palette.type = newValue;
                Quickshell.execDetached(["bash", "-c", `${Directories.wallpaperSwitchScriptPath} --noswitch`]);
            }
            options: [
                { displayName: Translation.tr("Automatic"), value: "auto" },
                { displayName: Translation.tr("Same as the image"), value: "scheme-content" },
                { displayName: Translation.tr("Expressive palette"), value: "scheme-expressive" },
                { displayName: Translation.tr("Exact colors"), value: "scheme-fidelity" },
                { displayName: Translation.tr("Fruit salad"), value: "scheme-fruit-salad" },
                { displayName: Translation.tr("Black and white"), value: "scheme-monochrome" },
                { displayName: Translation.tr("Neutral palette"), value: "scheme-neutral" },
                { displayName: Translation.tr("Rainbow palette"), value: "scheme-rainbow" },
                { displayName: Translation.tr("Calm"), value: "scheme-tonal-spot" }
            ]
        }
        SettingsOption {
            // search: діалог вибору файлів kde file picker dialog вікно файлів
            icon: "folder_open"
            label: Translation.tr("Select files in the system dialog")
            note: Translation.tr("For Ctrl+Super+T. When this is off, a gallery opens.")
            value: Config.options.wallpaperSelector.useSystemFileDialog
            onEdited: newValue => Config.options.wallpaperSelector.useSystemFileDialog = newValue
        }
        SettingsOption {
            // search: повний екран fullscreen hide
            icon: "fullscreen"
            label: Translation.tr("Hide behind a full-screen window")
            note: Translation.tr("The shell does not draw the wallpaper and widgets while you cannot see them. This uses less power.")
            value: page.background.hideWhenFullscreen
            onEdited: newValue => page.background.hideWhenFullscreen = newValue
        }
    }

    ContentSection {
        icon: "sync_alt"
        title: Translation.tr("Parallax effect")

        SettingsOption {
            // search: рух шпалер parallax workspace столи столами
            icon: "view_carousel"
            label: Translation.tr("Move the wallpaper with the workspaces")
            note: Translation.tr("The image moves a little when you change the workspace")
            value: page.parallax.enableWorkspace
            onEdited: newValue => page.parallax.enableWorkspace = newValue
        }
        SettingsChoice {
            // search: вертикальний горизонтальний parallax vertical direction
            shown: page.parallax.enableWorkspace
            enabled: !Appearance.workspaceDirection
            title: Translation.tr("Direction of movement")
            note: Appearance.workspaceDirection ? Translation.tr("Same as “%1” on the page “%2”").arg(Translation.tr("Change of workspaces")).arg(Translation.tr("Animations")) : ""
            currentValue: Appearance.workspaceDirection ? Appearance.workspaceDirection : page.parallax.vertical ? "vertical" : page.parallax.autoVertical ? "auto" : "horizontal"
            onSelected: newValue => {
                page.parallax.vertical = newValue === "vertical";
                page.parallax.autoVertical = newValue === "auto";
            }
            options: [
                { displayName: Translation.tr("Sideways"), value: "horizontal" },
                { displayName: Translation.tr("Up and down"), value: "vertical" },
                { displayName: Translation.tr("By the shape of the image"), value: "auto" }
            ]
        }
        SettingsOption {
            // search: parallax sidebar
            icon: "side_navigation"
            label: Translation.tr("Move when a sidebar opens")
            value: page.parallax.enableSidebar
            onEdited: newValue => page.parallax.enableSidebar = newValue
        }
        SettingsSlider {
            // search: масштаб zoom scale
            icon: "loupe"
            label: Translation.tr("Magnification of the wallpaper")
            note: Translation.tr("How much larger the image is than the screen. At a higher value, it moves more.")
            from: 100
            to: 200
            value: page.parallax.workspaceZoom * 100
            onEdited: newValue => page.parallax.workspaceZoom = newValue / 100
        }
    }
}
