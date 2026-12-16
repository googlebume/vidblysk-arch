pragma Singleton
import Quickshell

/**
 * Starts apps from the shell. The shell itself runs with QT_QPA_PLATFORMTHEME=qt6ct (see ~/.config/hypr/custom/bin/qs),
 * and apps that inherit it lose the KDE colors. Keybinds start apps with "kde", so the result is the same either way.
 */
Singleton {
    id: root
    // null removes a variable: shell.qml and the qs wrapper set these for the shell itself, and KDE pages would lose their controls with them
    readonly property var environment: ({
        QT_QPA_PLATFORMTHEME: "kde", MALLOC_CONF: null, QT_QUICK_CONTROLS_STYLE: null, QT_QUICK_FLICKABLE_WHEEL_DECELERATION: null,
        PLASMA_INTEGRATION_USE_PORTAL: "1", GTK_USE_PORTAL: "1" // Open and save dialogs come from the portal: the chosen file manager shows them
    })

    function command(args: var, workingDirectory: string): void {
        const context = { command: args, environment: root.environment };
        if (workingDirectory) context.workingDirectory = workingDirectory;
        Quickshell.execDetached(context);
    }
    function shell(line: string): void {
        root.command(["bash", "-c", line], "");
    }
    function open(url: string): void { // Instead of Qt.openUrlExternally, which passes the shell's own environment on
        root.command(["xdg-open", url], "");
    }
    /** With the app for plain text: without one for its own type xdg-open would show, for example, JSON in the browser.
     *  An app that is open on another workspace only asks for attention: focus-launch goes to it. A new window opens on this one */
    function edit(path: string): void {
        root.command(["bash", "-c", `app=$(xdg-mime query default text/plain)
[ -n "$app" ] || exec xdg-open "$1"
follow=~/.local/bin/focus-launch
[ -x "$follow" ] || exec gtk-launch "$app" "$1"
exec "$follow" "$(sed 's/[^[:alnum:]]/./g' <<<"\${app%.desktop}")" -- gtk-launch "$app" "$1"`, "edit", path], "");
    }
    function entry(desktopEntry: var): void { // A desktop entry or one of its actions
        if (desktopEntry) root.command(desktopEntry.command, desktopEntry.workingDirectory ?? "");
    }
}
