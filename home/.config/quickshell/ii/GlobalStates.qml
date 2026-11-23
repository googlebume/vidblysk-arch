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
    property bool systemMonitorOpen: false
    property Item systemMonitorItem: null // The menu bar item it opens from: every screen has one, the popup is on one screen
    property real mediaControlsCenter: -1 // Screen x of the menu bar item that opens the player, -1 when there is none
    // Screen x of the menu bar items that open the sidebars, for PanelFlow. The right one from the right edge: screens differ. -1: none
    property real sidebarLeftCenter: -1
    property real sidebarRightInset: -1
    property bool osdBrightnessOpen: false
    property bool osdVolumeOpen: false
    property bool oskOpen: false
    property bool overlayOpen: false
    property bool overviewOpen: false
    property bool quickLookOpen: false // A picture over the whole screen, see QuickLook.qml. false closes it
    property bool launchpadOpen: false
    property var lockClock // Where the clock of the desktop is: { x, y, onDark }, for HyprlockConfig.qml
    property real launchpadCenter: -1 // Screen x of the tile of the Dock that opened it. -1: opened another way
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

    // Only one of these is on the screen at a time: opening one, by whatever means, closes the others.
    // A new one is a line here. If it has a HoverPeek, that is found by name: fooOpen, fooPeek
    readonly property list<string> popups: [
        "sidebarLeftOpen",
        "sidebarRightOpen",
        "mediaControlsOpen",
        "systemMonitorOpen",
        "overviewOpen",
        "launchpadOpen",
    ]
    readonly property bool popupOpen: popups.some(isPopup)

    function peekOf(flag: string): HoverPeek {
        return root[flag.replace(/Open$/, "Peek")] ?? null;
    }
    function isPopup(flag: string): bool { // Open, and not a part of the desktop like a pinned or detached sidebar
        return root[flag] && (peekOf(flag)?.enabled ?? true);
    }
    function popupHeld(): bool { // Opened on purpose, not by passing over a button
        return popups.some(flag => isPopup(flag) && !peekOf(flag)?.active);
    }
    function closePopups(except: string): void {
        const others = popups.filter(flag => flag !== except && isPopup(flag));
        if (others.length > 0) GlobalFocusGrab.handOver();
        for (const flag of others) root[flag] = false;
    }
    function keepOnly(flag: string): void {
        if (isPopup(flag)) closePopups(flag);
    }
    Component.onCompleted: {
        for (const flag of popups) root[`${flag}Changed`].connect(() => keepOnly(flag));
    }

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
        onEnabledChanged: root.keepOnly(flag) // Back from being pinned or detached
    }
    readonly property HoverPeek sidebarRightPeek: HoverPeek {
        owner: root
        flag: "sidebarRightOpen"
        mode: Config.options.bar.openOn.rightSidebar
        onActiveChanged: if (!active) root.readNotifications() // Pinned
    }
    readonly property HoverPeek systemMonitorPeek: HoverPeek {
        owner: root
        flag: "systemMonitorOpen"
        mode: Config.options.bar.openOn.monitor
        interval: 0 // There is nothing to reach in it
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