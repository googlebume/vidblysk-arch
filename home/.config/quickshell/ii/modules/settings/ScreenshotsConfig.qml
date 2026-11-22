import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

ContentPage {
    id: page
    forceWidth: true

    readonly property var selector: Config.options.regionSelector
    readonly property bool circle: Config.options.search.imageSearch.useCircleSelection

    // The folder is only saved once it is known to exist
    component FolderField: SettingsField {
        id: field
        property bool optional: false
        property string missing // Typed, but there's no such folder
        signal chosen(string path)
        function expanded(text: string): string {
            return text.trim().replace(/^~(?=\/|$)/, FileUtils.trimFileProtocol(Directories.home)).replace(/(.)\/+$/, "$1");
        }
        wide: true
        check: text => {
            const path = expanded(text);
            if (missing && path === missing) return Translation.tr("There is no such folder");
            missing = "";
            if (!path) return optional ? "" : Translation.tr("Enter a folder");
            if (!path.startsWith("/")) return Translation.tr("A full path is needed, such as ~/Pictures");
            // These end up in shell commands
            return /["'`$\\]/.test(path) ? Translation.tr("Quotes, $ and \\ aren't supported in the path") : "";
        }
        onEdited: newValue => {
            const path = expanded(newValue);
            if (path) probe.look(path, false);
            else field.chosen("");
        }
        DialogButton {
            visible: field.missing !== ""
            Layout.leftMargin: 8
            buttonText: Translation.tr("Create folder")
            intent: "create"
            onClicked: probe.look(field.missing, true)
        }
        Process {
            id: probe
            property string path
            function look(folder: string, create: bool): void {
                path = folder;
                exec(["bash", "-c", '[ -n "$2" ] && mkdir -p -- "$1"; if [ -d "$1" ]; then [ -w "$1" ] && echo ok || echo readonly; elif [ -e "$1" ]; then echo file; else echo missing; fi', "_", folder, create ? "1" : ""]);
            }
            stdout: StdioCollector {
                onStreamFinished: {
                    const state = text.trim();
                    field.missing = state === "missing" ? probe.path : "";
                    field.error = { missing: Translation.tr("There is no such folder"), readonly: Translation.tr("You don't have permission to save to this folder"), file: Translation.tr("This is a file, not a folder") }[state] ?? "";
                    if (state === "ok") field.chosen(probe.path);
                }
            }
        }
    }

    ContentSection {
        icon: "folder"
        title: Translation.tr("Where to save")

        FolderField {
            // search: шлях папка screenshot path folder save
            title: Translation.tr("Screenshots")
            optional: true
            prompt: Translation.tr("Don't save, only copy")
            hint: Translation.tr("Screenshots are always copied to the clipboard. If this is empty, no file is saved")
            value: Config.options.screenSnip.savePath
            onChosen: path => Config.options.screenSnip.savePath = path
        }
        SettingsOption {
            // search: мініатюра прев'ю перегляд кут thumbnail preview corner quick look
            icon: "picture_in_picture"
            label: Translation.tr("Show a thumbnail after a screenshot")
            note: Config.options.screenSnip.savePath ? Translation.tr("Click it to look closer, or drag it to another program")
                : Translation.tr("Click it to look closer, or drag it to another program. The picture is kept on this computer for less than a day")
            value: Config.options.screenSnip.thumbnail
            onEdited: newValue => Config.options.screenSnip.thumbnail = newValue
        }
        FolderField {
            // search: шлях папка recording video path folder
            title: Translation.tr("Screen recordings")
            prompt: "~/Videos"
            value: Config.options.screenRecord.savePath
            onChosen: path => Config.options.screenRecord.savePath = path
        }
    }

    ContentSection {
        icon: "screenshot_region"
        title: Translation.tr("Selecting an area")

        SettingsOption {
            // search: windows regions hint
            icon: "select_window"
            label: Translation.tr("Suggest windows")
            note: Translation.tr("Click a window to capture all of it")
            value: page.selector.targetRegions.windows
            onEdited: newValue => page.selector.targetRegions.windows = newValue
        }
        SettingsOption {
            // search: layers шари
            icon: "right_panel_open"
            label: Translation.tr("Suggest panels")
            note: Translation.tr("Sidebars, notifications and other parts of the shell")
            value: page.selector.targetRegions.layers
            onEdited: newValue => page.selector.targetRegions.layers = newValue
        }
        SettingsOption {
            // search: content images
            icon: "nearby"
            label: Translation.tr("Suggest pictures and blocks")
            note: Translation.tr("They are found on your computer from the picture itself, sometimes with mistakes")
            value: page.selector.targetRegions.content
            onEdited: newValue => page.selector.targetRegions.content = newValue
        }
        SettingsOption {
            // search: приціл aim lines
            icon: "point_scan"
            label: Translation.tr("Lines across the screen at the pointer")
            value: page.selector.rect.showAimLines
            onEdited: newValue => page.selector.rect.showAimLines = newValue
        }
        SettingsChoice {
            // search: редактор анотації малювати стрілки annotation satty swappy
            title: Translation.tr("Screenshot editor")
            note: Translation.tr("Opens when you select an area with the right mouse button")
            currentValue: page.selector.annotation.useSatty
            onSelected: newValue => page.selector.annotation.useSatty = newValue
            options: [
                { displayName: "Swappy", value: false },
                { displayName: "Satty", value: true }
            ]
        }
    }

    ContentSection {
        icon: "image_search"
        title: Translation.tr("Image search")

        SettingsChoice {
            // search: гугл обвести circle to search
            title: Translation.tr("Selection for Google Lens")
            currentValue: page.circle
            onSelected: newValue => Config.options.search.imageSearch.useCircleSelection = newValue
            options: [
                { displayName: Translation.tr("Rectangle"), icon: "activity_zone", value: false },
                { displayName: Translation.tr("Circle"), icon: "gesture", value: true }
            ]
        }
        SettingsSlider {
            // search: stroke width
            shown: page.circle
            icon: "eraser_size_3"
            label: Translation.tr("Line thickness")
            from: 1
            to: 20
            format: v => Translation.tr("%1 px").arg(Math.round(v))
            value: page.selector.circle.strokeWidth
            onCommitted: newValue => page.selector.circle.strokeWidth = newValue
        }
        SettingsSlider {
            // search: padding відступ
            shown: page.circle
            icon: "padding"
            label: Translation.tr("Margin around the circled area")
            from: 0
            to: 100
            stepSize: 5
            format: v => Translation.tr("%1 px").arg(Math.round(v))
            value: page.selector.circle.padding
            onCommitted: newValue => page.selector.circle.padding = newValue
        }
    }

    ContentSection {
        icon: "layers"
        title: Translation.tr("Overlay")

        SettingsNote {
            text: Translation.tr("Widgets on top of windows and games. Press Super+G to open it")
        }
        SettingsOption {
            // search: overlay dim темний фон
            icon: "texture"
            label: Translation.tr("Darken the screen")
            value: Config.options.overlay.darkenScreen
            onEdited: newValue => Config.options.overlay.darkenScreen = newValue
        }
        SettingsOption {
            // search: анімація overlay zoom animation
            icon: "high_density"
            label: Translation.tr("Zoom in when opening")
            value: Config.options.overlay.openingZoomAnimation
            onEdited: newValue => Config.options.overlay.openingZoomAnimation = newValue
        }
        SettingsSlider {
            // search: прозорість overlay opacity clickthrough
            icon: "opacity"
            label: Translation.tr("Visibility of pinned widgets")
            note: Translation.tr("For those that let clicks through while the overlay is closed")
            from: 10
            to: 100
            stepSize: 5
            value: Config.options.overlay.clickthroughOpacity * 100
            onEdited: newValue => Config.options.overlay.clickthroughOpacity = newValue / 100
        }
        SettingsField {
            // search: crosshair valorant
            wide: true
            title: Translation.tr("Crosshair code")
            prompt: "0;P;d;1;0l;10;0o;2;1b;0"
            hint: Translation.tr("In the Valorant format. To keep the crosshair on screen, pin it in the overlay")
            value: Config.options.crosshair.code
            onEdited: newValue => Config.options.crosshair.code = newValue.trim()
        }
        SettingsLink {
            // search: crosshair editor vcrdb
            icon: "point_scan"
            label: Translation.tr("Draw a crosshair")
            note: Translation.tr("Opens an editor at vcrdb.net. Paste the finished code above")
            onClicked: Launch.open(`https://www.vcrdb.net/builder?c=${encodeURIComponent(Config.options.crosshair.code)}`)
        }
        SettingsField {
            // search: floating image gif
            wide: true
            title: Translation.tr("Picture on top of windows")
            prompt: Translation.tr("Link or path to a file")
            value: Config.options.overlay.floatingImage.imageSource
            onEdited: newValue => Config.options.overlay.floatingImage.imageSource = newValue.trim()
        }
    }
}
