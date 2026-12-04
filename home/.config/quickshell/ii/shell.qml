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

ShellRoot {
    id: root

    ReloadPopup {}
    ThemeFade {}
    UiState { look: Appearance.kitLook; ready: MaterialThemeLoader.lastContent !== "" }

    // A closed panel leaves garbage that keeps its items in memory, and the engine is in no hurry. Swept once nothing is open and still
    readonly property bool anyOpen: GlobalStates.crosshairOpen || GlobalStates.sidebarLeftOpen || GlobalStates.sidebarRightOpen || GlobalStates.mediaControlsOpen || GlobalStates.osdBrightnessOpen || GlobalStates.osdVolumeOpen || GlobalStates.oskOpen || GlobalStates.overlayOpen || GlobalStates.overviewOpen || GlobalStates.launchpadOpen || GlobalStates.quickLookOpen || GlobalStates.regionSelectorOpen || GlobalStates.searchOpen || GlobalStates.screenTranslatorOpen || GlobalStates.sessionOpen || GlobalStates.wallpaperSelectorOpen
    onAnyOpenChanged: anyOpen ? sweep.stop() : sweep.restart()
    Timer {
        id: sweep
        interval: 4000
        onTriggered: gc()
    }

    Component.onCompleted: {
        sweep.restart();
        Directories.clearCaches()
        Appearance.kitLook.overOthers = true
        MaterialThemeLoader.owner = true
        MaterialThemeLoader.reapplyTheme()
        Hyprsunset.load()
        FirstRunExperience.load()
        ConflictKiller.load()
        Cliphist.refresh()
        Wallpapers.load()
        Updates.load()
        WindowPlaces.load()
    }


    // The rounding of windows used to be an option of Hyprland, and would still win over windowCorners
    readonly property var oldRounding: Config.ready ? HyprSettings.values["decoration:rounding"] : undefined
    onOldRoundingChanged: {
        if (oldRounding === undefined) return;
        Config.options.appearance.apple.kit.windowCorners = oldRounding;
        Qt.callLater(() => HyprSettings.reset(["decoration:rounding"]));
        hyprlandReloadTimer.restart(); // apple.lua reads the file, and the new value is not in it yet
    }

    function applyLens(): void {
        glassProc.request();
        if (Config.options.appearance.terminal.refraction) hyprlandReloadTimer.restart(); // The window rule of terminals depends on the lens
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
        function onBlurVibrancyChanged() { glassProc.request(); }
        function onBlurNoiseChanged() { glassProc.request(); }
        function onRefractionChanged() { root.applyLens(); }
        function onIncreaseContrastChanged() { root.applyLens(); }
        function onWindowBlurChanged() { hyprlandReloadTimer.restart(); }
        function onShadowsChanged() { hyprlandReloadTimer.restart(); }
        function onShadowStrengthChanged() { glassProc.request(); }
        function onReduceMotionChanged() { hyprlandReloadTimer.restart(); }
    }
    Connections {
        target: Config.options.appearance.apple.kit
        enabled: Config.ready
        function onWindowCornersChanged() { glassProc.request(); }
        function onGlassBendChanged() { lensTimer.restart(); }
        function onGlassRimChanged() { lensTimer.restart(); }
        function onCornersChanged() { appsThemeTimer.start(); }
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
        // dialogStyle and previewStyle are not here: Hyprland does not know these
        function onSidebarStyleChanged() { hyprlandReloadTimer.restart(); }
        function onPlayerStyleChanged() { hyprlandReloadTimer.restart(); }
        function onPopupStyleChanged() { hyprlandReloadTimer.restart(); }
        function onNotificationStyleChanged() { hyprlandReloadTimer.restart(); }
        function onOsdStyleChanged() { hyprlandReloadTimer.restart(); }
        function onSearchStyleChanged() { hyprlandReloadTimer.restart(); }
        function onSheetStyleChanged() { hyprlandReloadTimer.restart(); }
        function onKeyboardStyleChanged() { hyprlandReloadTimer.restart(); }
        function onScreenStyleChanged() { hyprlandReloadTimer.restart(); }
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
        function onSpecularChanged() {
            appsThemeTimer.start();
            lensTimer.restart();
        }
        function onRefractionChanged() { appsThemeTimer.start(); }
        function onIncreaseContrastChanged() { appsThemeTimer.start(); }
        function onReduceMotionChanged() { appsThemeTimer.start(); }
    }
    Connections {
        target: Config.options.appearance.apple.surfaces
        enabled: Config.ready
        function onQtAppsChanged() { appsThemeTimer.start(); }
        function onDockChanged() { glassProc.request(); }
    }
    Connections {
        target: Config.options.dock
        enabled: Config.ready
        function onStyleChanged() { glassProc.request(); }
        function onBlurChanged() { glassProc.request(); }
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
                controls: Config.options.windows.showTitlebar, corners: options.kit.corners / 100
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

    // By file name, and only once the options are read: a type named here is compiled at the start
    LazyLoader {
        source: Config.ready ? Quickshell.shellPath("panelFamilies/IllogicalImpulseFamily.qml") : ""
        active: Config.ready
    }
}
