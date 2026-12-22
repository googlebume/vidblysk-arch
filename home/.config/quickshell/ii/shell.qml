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

    Component.onCompleted: {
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
        function onShadowsChanged() { hyprlandReloadTimer.restart(); }
        function onReduceMotionChanged() { hyprlandReloadTimer.restart(); }
    }
    // Qt and GTK apps follow the shell
    Connections {
        target: MaterialThemeLoader
        function onApplied() { appsThemeTimer.restart(); }
    }
    Connections {
        target: Config.options.appearance.apple
        enabled: Config.ready
        function onFontChanged() { appsThemeTimer.restart(); }
        function onGlassChanged() { appsThemeTimer.restart(); }
        function onSpecularChanged() { appsThemeTimer.restart(); }
        function onIncreaseContrastChanged() { appsThemeTimer.restart(); }
        function onReduceMotionChanged() { appsThemeTimer.restart(); }
    }
    Timer {
        id: appsThemeTimer
        interval: 1500 // Let matugen finish writing the GTK files
        onTriggered: {
            if (!Config.ready) return restart();
            const options = Config.options.appearance.apple;
            const palette = AppleDesign.palette(Appearance.m3colors.darkmode, JSON.parse(MaterialThemeLoader.lastContent).primary);
            for (const role in palette) palette[role] = Qt.color(palette[role]).toString();
            Quickshell.execDetached([Quickshell.shellPath("scripts/colors/apple_apps.py"), JSON.stringify({
                dark: Appearance.m3colors.darkmode,
                font: options.font, accent: options.accent, glass: options.glass, palette: palette,
                specular: options.specular, contrast: options.increaseContrast, motion: !options.reduceMotion
            })]);
        }
    }
    Connections {
        target: Config.options.appearance.terminal
        enabled: Config.ready
        function onBlurChanged() { hyprlandReloadTimer.restart(); }
        function onOpacityChanged() { terminalThemeTimer.restart(); }
    }
    Timer {
        id: terminalThemeTimer
        interval: 300
        onTriggered: Quickshell.execDetached([Quickshell.shellPath("scripts/colors/applycolor.sh")])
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

    component PanelFamilyLoader: LazyLoader {
        required property string identifier
        property bool extraCondition: true
        active: Config.ready && Config.options.panelFamily === identifier && extraCondition
    }
    
    PanelFamilyLoader {
        identifier: "ii"
        component: IllogicalImpulseFamily {}
    }

    PanelFamilyLoader {
        identifier: "waffle"
        component: WaffleFamily {}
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

