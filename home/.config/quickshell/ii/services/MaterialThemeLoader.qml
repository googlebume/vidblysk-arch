pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

/**
 * Automatically reloads generated material colors.
 * It is necessary to run reapplyTheme() on startup because Singletons are lazily loaded.
 */
Singleton {
    id: root
    property string filePath: Directories.generatedMaterialThemePath

    function reapplyTheme() {
        themeFileView.reload()
    }

    property string lastContent: ""
    signal applied()

    Connections { // Re-derive colors when the design settings change
        target: Config.options.appearance.apple
        function onAccentChanged() { root.applyColors(root.lastContent); }
        function onIncreaseContrastChanged() { root.applyColors(root.lastContent); }
    }

    function isDark(json): bool {
        return Qt.color(json.background).hslLightness < 0.5;
    }

    function applyColors(fileContent) {
        if (!fileContent) return;
        const json = JSON.parse(fileContent);
        const dark = root.isDark(json);
        // An earlier run of the script can still write the theme that was just left
        if (switcher.running && dark !== root.targetDark) return;
        root.lastContent = fileContent;
        const colors = {};
        for (const key in json) // snake_case to camelCase
            colors[key.replace(/_([a-z])/g, (g) => g[1].toUpperCase())] = json[key];
        if (Appearance.apple) Object.assign(colors, AppleDesign.palette(dark, json.primary));
        // Every color is set once: the whole shell depends on them
        Appearance.m3colors.darkmode = dark;
        for (const role in colors)
            Appearance.m3colors[`m3${role}`] = colors[role];
        root.applied();
    }

    // Light and dark. The shell shows the other theme at once, switchwall.sh brings the apps after it
    property bool owner: false // Set in shell.qml. The settings window asks the shell instead
    property bool targetDark: true
    signal modeRequested()
    signal modeSettled()

    function setDarkMode(dark: bool): void {
        const mode = dark ? "dark" : "light";
        if (!root.owner) {
            Quickshell.execDetached(["bash", "-c", 'qs -p "$1" ipc call theme set "$2" || "$3" --mode "$2" --noswitch',
                "bash", Quickshell.shellPath(""), mode, Directories.wallpaperSwitchScriptPath]);
            return;
        }
        root.targetDark = dark;
        root.modeRequested(); // ThemeFade calls commitMode()
    }

    function commitMode(): void {
        const modes = modesFileView.text();
        if (modes && Config.options.appearance.wallpaperTheming.enableAppsAndShell)
            root.applyColors(JSON.stringify(JSON.parse(modes)[root.targetDark ? "dark" : "light"]));
        if (!switcher.running) switcher.start();
    }

    Process {
        id: switcher
        property bool dark
        function start(): void {
            dark = root.targetDark;
            command = [Directories.wallpaperSwitchScriptPath, "--mode", dark ? "dark" : "light", "--noswitch"];
            running = true;
        }
        onExited: {
            if (dark !== root.targetDark) Qt.callLater(start); // Changed while it was running
            else root.modeSettled();
        }
    }

    FileView {
        id: modesFileView
        path: Qt.resolvedUrl(Directories.generatedMaterialModesPath)
        watchChanges: true
        printErrors: false // Doesn't exist until colors are generated for the first time
        onFileChanged: reload()
    }

    function resetFilePathNextTime() {
        resetFilePathNextWallpaperChange.enabled = true
    }

    Connections {
        id: resetFilePathNextWallpaperChange
        enabled: false
        target: Config.options.background
        function onWallpaperPathChanged() {
            root.filePath = ""
            root.filePath = Directories.generatedMaterialThemePath
            resetFilePathNextWallpaperChange.enabled = false
        }
    }

    Timer {
        id: delayedFileRead
        interval: Config.options?.hacks?.arbitraryRaceConditionDelay ?? 100
        repeat: false
        running: false
        onTriggered: {
            root.applyColors(themeFileView.text())
        }
    }

	FileView { 
        id: themeFileView
        path: Qt.resolvedUrl(root.filePath)
        watchChanges: true
        onFileChanged: {
            this.reload()
            delayedFileRead.start()
        }
        onLoadedChanged: {
            const fileContent = themeFileView.text()
            root.applyColors(fileContent)
        }
        onLoadFailed: root.resetFilePathNextTime();
    }

    function toggleLightDark() {
        root.setDarkMode(!Appearance.m3colors.darkmode);
    }

    GlobalShortcut {
        name: "toggleLightDark"
        description: "Toggles between dark theme and light theme"

        onPressed: {
            root.toggleLightDark();
        }
    }

    IpcHandler {
        target: "theme"

        function toggleLightDark(): void {
            root.toggleLightDark();
        }

        function set(mode: string): void { // "dark" or "light"
            root.setDarkMode(mode === "dark");
        }
    }
}
