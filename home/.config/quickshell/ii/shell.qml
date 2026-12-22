//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

// Remove two slashes below and adjust the value to change the UI scale
////@ pragma Env QT_SCALE_FACTOR=1

import "modules/common"
import "services"
import "panelFamilies"

import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

ShellRoot {
    id: root

    // Stuff for every panel family
    ReloadPopup {}
    ThemeFade {}

    Component.onCompleted: {
        MaterialThemeLoader.owner = true
        MaterialThemeLoader.reapplyTheme()
        Hyprsunset.load()
        FirstRunExperience.load()
        ConflictKiller.load()
        Cliphist.refresh()
        Wallpapers.load()
        Updates.load()
    }


    // ~/.config/hypr/custom/apple.lua reads these from config.json, so Hyprland has to reload when they change
    Connections {
        target: Config.options.appearance.apple
        enabled: Config.ready
        function onGlassChanged() { hyprlandReloadTimer.restart(); }
        function onBlurChanged() { hyprlandReloadTimer.restart(); }
        function onBlurStrengthChanged() {
            glassProc.request();
            lensTimer.restart();
        }
        function onBlurVibrancyChanged() {
            glassProc.request();
            lensTimer.restart();
        }
        function onBlurNoiseChanged() { glassProc.request(); }
        function onRefractionChanged() { glassProc.request(); }
        function onIncreaseContrastChanged() { glassProc.request(); }
        function onWindowBlurChanged() { hyprlandReloadTimer.restart(); }
        function onShadowsChanged() { hyprlandReloadTimer.restart(); }
        function onShadowStrengthChanged() { glassProc.request(); }
        function onReduceMotionChanged() { hyprlandReloadTimer.restart(); }
    }
    Connections {
        target: Config.options.appearance.apple.motion
        enabled: Config.ready
        function onAnimationsChanged() {
            hyprlandReloadTimer.restart();
            appsThemeTimer.start();
        }
        function onWindowAnimationsChanged() { hyprlandReloadTimer.restart(); }
        function onWindowSpeedChanged() { hyprlandReloadTimer.restart(); }
        function onWindowStyleChanged() { hyprlandReloadTimer.restart(); }
        function onWorkspaceStyleChanged() { hyprlandReloadTimer.restart(); }
        function onPanelStyleChanged() { hyprlandReloadTimer.restart(); }
    }
    // Qt and GTK apps follow the shell
    Connections {
        target: MaterialThemeLoader
        function onApplied() { appsThemeTimer.start(); }
        function onModeSettled() { // Everything is written already
            appsProc.request();
        }
    }
    Connections {
        target: Config.options.appearance.apple
        enabled: Config.ready
        function onFontChanged() { appsThemeTimer.start(); }
        function onGlassChanged() { appsThemeTimer.start(); }
        function onGlassLevelChanged() { if (Config.options.appearance.apple.glass === "custom") appsThemeTimer.start(); }
        function onSpecularChanged() { appsThemeTimer.start(); }
        function onRefractionChanged() { appsThemeTimer.start(); }
        function onIncreaseContrastChanged() { appsThemeTimer.start(); }
        function onReduceMotionChanged() { appsThemeTimer.start(); }
    }
    Connections {
        target: Config.options.appearance.apple.surfaces
        enabled: Config.ready
        function onQtAppsChanged() { appsThemeTimer.start(); }
    }
    Connections {
        target: Config.options.windows
        enabled: Config.ready
        function onShowTitlebarChanged() { appsThemeTimer.start(); }
    }
    Timer {
        id: appsThemeTimer
        interval: 40 // Several options may change together
        onTriggered: appsProc.request()
    }
    LiveProcess { // Open apps follow a slider while it moves
        id: appsProc
        command: [Quickshell.shellPath("scripts/colors/apple_apps.py"), JSON.stringify(look)]
        property var look: ({})
        function request(): void {
            if (!Config.ready || !MaterialThemeLoader.lastContent) return appsThemeTimer.restart();
            if (running) {
                again = true;
                return;
            }
            const options = Config.options.appearance.apple, primary = JSON.parse(MaterialThemeLoader.lastContent).primary;
            const paletteOf = dark => {
                const palette = AppleDesign.palette(dark, primary);
                for (const role in palette) palette[role] = Qt.color(palette[role]).toString();
                return palette;
            };
            look = {
                dark: Appearance.m3colors.darkmode, palette: paletteOf(Appearance.m3colors.darkmode), other: paletteOf(!Appearance.m3colors.darkmode),
                font: options.font, accent: options.accent, glass: 1 - Appearance.glass.qtApps.transparency,
                specular: options.specular, refraction: options.refraction, contrast: options.increaseContrast, motion: !Appearance.reduceMotion,
                controls: Config.options.windows.showTitlebar
            };
            running = true;
        }
    }
    Connections {
        target: Config.options.appearance.terminal
        enabled: Config.ready
        function onBlurChanged() { hyprlandReloadTimer.restart(); }
        function onRefractionChanged() { hyprlandReloadTimer.restart(); }
        function onOpacityChanged() { terminalProc.request(); }
    }
    // These follow a slider while it moves, without a reload of Hyprland
    LiveProcess {
        id: glassProc
        command: ["hyprctl", "eval", "apple_glass()"] // Defined in ~/.config/hypr/custom/apple.lua
    }
    LiveProcess {
        id: terminalProc
        command: [Quickshell.shellPath("scripts/colors/applycolor.sh")]
    }
    Timer { // The lens is a shader, built again when the slider stops
        id: lensTimer
        interval: 400
        onTriggered: Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/custom/glass/apply.sh"])
    }
    Timer {
        id: hyprlandReloadTimer
        interval: 300
        onTriggered: Quickshell.execDetached(["hyprctl", "reload"])
    }

    // Panel families
    property list<string> families: ["ii", "waffle"]
    function cyclePanelFamily() {
        const currentIndex = families.indexOf(Config.options.panelFamily)
        const nextIndex = (currentIndex + 1) % families.length
        Config.options.panelFamily = families[nextIndex]
    }

    // By file name, and only once it is wanted: a type named here, or a source, is compiled at the start and takes
    // about 20 MB even for the family that isn't used
    component PanelFamilyLoader: LazyLoader {
        required property string identifier
        required property string file
        property bool extraCondition: true
        readonly property bool wanted: Config.ready && Config.options.panelFamily === identifier && extraCondition
        source: wanted ? Quickshell.shellPath(file) : ""
        active: wanted
    }
    
    PanelFamilyLoader {
        identifier: "ii"
        file: "panelFamilies/IllogicalImpulseFamily.qml"
    }

    PanelFamilyLoader {
        identifier: "waffle"
        file: "panelFamilies/WaffleFamily.qml"
    }


    // Shortcuts
    IpcHandler {
        target: "panelFamily"

        function cycle(): void {
            root.cyclePanelFamily()
        }
    }

    GlobalShortcut {
        name: "panelFamilyCycle"
        description: "Cycles panel family"

        onPressed: root.cyclePanelFamily()
    }
}

