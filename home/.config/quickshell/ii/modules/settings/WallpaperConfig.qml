import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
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

            StyledImage {
                id: preview
                readonly property bool video: /\.(mp4|webm|mkv|avi|mov)$/i.test(page.background.wallpaperPath)
                Layout.preferredWidth: Math.max(150, Math.min(270, parent.width - 230))
                Layout.preferredHeight: 169
                fillMode: Image.PreserveAspectCrop
                source: video ? page.background.thumbnailPath : page.background.wallpaperPath
                sourceSize: Qt.size(540, 338)
                cache: false
                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: preview.width
                        height: preview.height
                        radius: Appearance.rounding.small
                    }
                }
            }

            ColumnLayout {
                spacing: 8
                RippleButtonWithIcon {
                    // search: змінити картинку фон файл change choose picture
                    Layout.fillWidth: true
                    materialIcon: "wallpaper"
                    mainText: Translation.tr("Choose file…")
                    onClicked: Quickshell.execDetached(["bash", "-c", Directories.wallpaperSwitchScriptPath])
                }
                RippleButtonWithIcon {
                    // search: випадкові аніме random anime konachan
                    Layout.fillWidth: true
                    visible: Config.options.policies.weeb === 1
                    enabled: !randomWallProc.running
                    materialIcon: "ifl"
                    mainText: Translation.tr("Random from Konachan")
                    onClicked: randomWallProc.start("random_konachan_wall")
                }
                SettingsNote {
                    text: randomWallProc.running ? Translation.tr("Downloading…")
                        : randomWallProc.failed ? Translation.tr("Couldn't download. Check your internet connection")
                        : Config.options.policies.weeb === 1 ? Translation.tr("Random ones are saved to Pictures/Wallpapers") : ""
                }
            }
        }
        SettingsPicker {
            // search: кольори схема palette colors scheme material matugen
            title: Translation.tr("Palette from the wallpaper")
            note: Translation.tr("For terminal colors and the “From wallpaper” accent color")
            currentValue: Config.options.appearance.palette.type
            onSelected: newValue => {
                Config.options.appearance.palette.type = newValue;
                Quickshell.execDetached(["bash", "-c", `${Directories.wallpaperSwitchScriptPath} --noswitch`]);
            }
            options: [
                { displayName: Translation.tr("Automatic"), value: "auto" },
                { displayName: Translation.tr("As in the picture"), value: "scheme-content" },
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
            // search: діалог вибору файлів kde file picker dialog
            icon: "folder_open"
            label: Translation.tr("Choose in the system file dialog")
            note: Translation.tr("For Ctrl+Super+T. When off, a gallery with thumbnails opens")
            value: Config.options.wallpaperSelector.useSystemFileDialog
            onEdited: newValue => Config.options.wallpaperSelector.useSystemFileDialog = newValue
        }
        SettingsOption {
            // search: повний екран fullscreen hide
            icon: "fullscreen"
            label: Translation.tr("Hide behind a full-screen window")
            note: Translation.tr("The wallpaper and widgets aren't drawn while you can't see them. This saves power")
            value: page.background.hideWhenFullscreen
            onEdited: newValue => page.background.hideWhenFullscreen = newValue
        }
    }

    ContentSection {
        icon: "sync_alt"
        title: Translation.tr("Parallax effect")

        SettingsOption {
            // search: рух шпалер parallax workspace
            icon: "view_carousel"
            label: Translation.tr("Move the wallpaper with workspaces")
            note: Translation.tr("The picture shifts a little when you switch workspaces")
            value: page.parallax.enableWorkspace
            onEdited: newValue => page.parallax.enableWorkspace = newValue
        }
        SettingsChoice {
            // search: вертикальний горизонтальний parallax vertical direction
            enabled: page.parallax.enableWorkspace && !Appearance.workspaceDirection
            title: Translation.tr("Direction of movement")
            note: Appearance.workspaceDirection ? Translation.tr("Same as “%1” on the page “%2”").arg(Translation.tr("Switching workspaces")).arg(Translation.tr("Animations")) : ""
            currentValue: Appearance.workspaceDirection ? Appearance.workspaceDirection : page.parallax.vertical ? "vertical" : page.parallax.autoVertical ? "auto" : "horizontal"
            onSelected: newValue => {
                page.parallax.vertical = newValue === "vertical";
                page.parallax.autoVertical = newValue === "auto";
            }
            options: [
                { displayName: Translation.tr("Sideways"), value: "horizontal" },
                { displayName: Translation.tr("Up and down"), value: "vertical" },
                { displayName: Translation.tr("By picture shape"), value: "auto" }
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
            label: Translation.tr("Wallpaper zoom")
            note: Translation.tr("How far the picture extends beyond the screen. The more it does, the more it moves")
            from: 100
            to: 200
            value: page.parallax.workspaceZoom * 100
            onEdited: newValue => page.parallax.workspaceZoom = newValue / 100
        }
    }
}
