import qs.modules.common
import qs.services
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
pragma Singleton
pragma ComponentBehavior: Bound

Singleton {
    id: root
    property bool barOpen: true
    property bool crosshairOpen: false
    property bool sidebarLeftOpen: false
    property bool sidebarRightOpen: false
    property bool mediaControlsOpen: false
    property real mediaControlsCenter: -1 // Screen x of the menu bar item that opens the player, -1 when there is none
    property bool osdBrightnessOpen: false
    property bool osdVolumeOpen: false
    property bool oskOpen: false
    property bool overlayOpen: false
    property bool overviewOpen: false
    property bool launchpadOpen: false
    property var lockClock // Where the clock of the desktop is: { x, y, onDark }, for HyprlockConfig.qml
    property bool regionSelectorOpen: false
    property bool searchOpen: false
    property bool screenLocked: false
    property bool screenLockContainsCharacters: false
    property bool screenUnlockFailed: false
    property bool screenTranslatorOpen: false
    property bool sessionOpen: false
    property bool superDown: false
    property bool superReleaseMightTrigger: true
    property bool wallpaperSelectorOpen: false
    property bool workspaceShowNumbers: false

    // The panels that can open by hovering their bar button
    readonly property HoverPeek mediaControlsPeek: HoverPeek {
        owner: root
        flag: "mediaControlsOpen"
        mode: Config.options.bar.openOn.player
    }
    readonly property HoverPeek sidebarLeftPeek: HoverPeek {
        owner: root
        flag: "sidebarLeftOpen"
        mode: Config.options.bar.openOn.leftSidebar
        onActiveChanged: if (active) root.sidebarRightPeek.closePeek()
    }
    readonly property HoverPeek sidebarRightPeek: HoverPeek {
        owner: root
        flag: "sidebarRightOpen"
        mode: Config.options.bar.openOn.rightSidebar
        onActiveChanged: {
            if (active) root.sidebarLeftPeek.closePeek();
            else root.readNotifications(); // Pinned
        }
    }

    function readNotifications(): void { // Passing over the button doesn't count as reading them
        if (!root.sidebarRightOpen || root.sidebarRightPeek.active) return;
        Notifications.timeoutAll();
        Notifications.markAllRead();
    }
    onSidebarRightOpenChanged: readNotifications()

    GlobalShortcut {
        name: "workspaceNumber"
        description: "Hold to show workspace numbers, release to show icons"

        onPressed: {
            root.superDown = true
        }
        onReleased: {
            root.superDown = false
        }
    }
}