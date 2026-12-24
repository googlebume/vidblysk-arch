pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import "../../functions/lockMove.js" as LockMove
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root

    required property Component lockSurface
    property alias context: lockContext
    property Component sessionLockSurface: WlSessionLockSurface {
        id: sessionLockSurface
        color: "transparent"
        Loader {
            active: GlobalStates.screenLocked
            anchors.fill: parent
            opacity: active ? 1 : 0
            Behavior on opacity {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }
            sourceComponent: root.lockSurface
        }
    }

    Process {
        id: unlockKeyringProc
        onExited: (exitCode, exitStatus) => {
            KeyringStorage.fetchKeyringData();
        }
    }
    function unlockKeyring() {
        unlockKeyringProc.exec({
            environment: ({
                "UNLOCK_PASSWORD": lockContext.currentText
            }),
            command: ["bash", "-c", Quickshell.shellPath("scripts/keyring/unlock.sh")]
        })
    }

    // This stores all the information shared between the lock surfaces on each screen.
    // https://github.com/quickshell-mirror/quickshell-examples/tree/master/lockscreen
    LockContext {
        id: lockContext

        Connections {
            target: GlobalStates
            function onScreenLockedChanged() {
                if (GlobalStates.screenLocked) {
                    LockLook.measure();
                    lockContext.reset();
                    lockContext.tryFingerUnlock();
                }
            }
        }

        onUnlocked: (targetAction) => {
            // Perform the target action if it's not just unlocking
            if (targetAction == LockContext.ActionEnum.Poweroff) {
                Session.poweroff();
                return;
            } else if (targetAction == LockContext.ActionEnum.Reboot) {
                Session.reboot();
                return;
            }

            // Unlock the keyring if configured to do so
            if (Config.options.lock.security.unlockKeyring) root.unlockKeyring(); // Async

            // Unlock the screen before exiting, or the compositor will display a
            // fallback lock you can't interact with.
            GlobalStates.screenLocked = false;

            if (targetAction == LockContext.ActionEnum.Edit) root.edit();

            // Reset
            lockContext.reset();

            // Post-unlock actions
            if (lockContext.alsoInhibitIdle) {
                lockContext.alsoInhibitIdle = false;
                Idle.toggleInhibit(true);
            }
        }
    }

    WlSessionLock {
        id: lock
        locked: GlobalStates.screenLocked
        surface: root.sessionLockSurface
    }

    // The one way in from both lock screens. DesktopEdit is asked from outside and not by its name: an error in the widgets must not take
    // the lock screen away. Then the page of the settings opens instead
    function edit(): void {
        Quickshell.execDetached(["bash", "-c", 'timeout 5 qs -p "$1" ipc call desktopEdit lock || exec "$1/scripts/settings.sh" lock', "_", Quickshell.shellDir]);
    }
    Process { // The button of hyprlock leaves its mark in the file of lock.sh. hyprlock ends with the right password, or when it dies: then the screen is still locked
        id: hyprlockWatch
        running: true // The shell may have started after the button was pressed
        command: ["bash", "-c", `
            mark=$XDG_RUNTIME_DIR/ii-lock-action; wanted=
            while pidof -q hyprlock; do
                [ "$(cat "$mark" 2>/dev/null)" = edit ] && wanted=1 || exit 1
                sleep 0.2
            done
            sleep 0.3; [ "$wanted" ] && [ "$(hyprctl locked)" != true ]`]
        onExited: code => { if (code === 0 && !GlobalStates.screenLocked) root.edit(); }
    }

    function lock() {
        // The script knows whether hyprlock already holds the screen, and calls lockHere() if this lock screen is the chosen one
        Quickshell.execDetached(["bash", "-c", '"$1" || qs -p "$2" ipc call lock lockHere', "_",
            `${FileUtils.trimFileProtocol(Directories.config)}/hypr/hyprlock/lock.sh`, Quickshell.shellDir]);
    }

    HyprlockConfig {
        fingerprint: lockContext.fingerprintsConfigured
    }

    IpcHandler {
        target: "lock"

        function activate(): void {
            root.lock();
        }
        function lockHere(): void { // Only for lock.sh
            GlobalStates.screenLocked = true;
        }
        function isLocked(): bool {
            return lock.secure;
        }
        function editLater(): void { // Only for the button of hyprlock
            hyprlockWatch.running = false;
            hyprlockWatch.running = true;
        }
        function focus(): void {
            lockContext.shouldReFocus();
        }
    }

    GlobalShortcut {
        name: "lock"
        description: "Locks the screen"

        onPressed: {
            root.lock()
        }
    }

    GlobalShortcut {
        name: "lockFocus"
        description: "Re-focuses the lock screen. This is because Hyprland after waking up for whatever reason"
            + "decides to keyboard-unfocus the lock screen"

        onPressed: {
            lockContext.shouldReFocus();
        }
    }

    function moveSettings(): void {
        const lock = Config.options.lock;
        if (Config.ready && !lock.moved) LockMove.put(LockMove.moved(Config.options.background.widgets.clock, lock), lock);
    }
    Component.onCompleted: moveSettings()

    function initIfReady() {
        if (!Config.ready || !Persistent.ready) return;
        KeyringStorage.fetchKeyringData(); // The lock at login is in hypr/custom/execs.lua
    }
    Connections {
        target: Config
        function onReadyChanged() {
            root.moveSettings();
            root.initIfReady();
        }
    }
    Connections {
        target: Persistent
        function onReadyChanged() {
            root.initIfReady();
        }
    }
}
