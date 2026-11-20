pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.bar.weather
import qs.kit
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Wayland

/**
 * macOS menu bar: app name on the left, workspaces in the middle, status items and the clock on the right.
 */
Item {
    id: root
    readonly property var screen: root.QsWindow.window?.screen
    readonly property bool compact: (screen?.width ?? 1920) <= Appearance.sizes.barShortenScreenWidthThreshold

    component StatusIcon: SIcon {
        Layout.alignment: Qt.AlignVCenter
        size: Appearance.font.pixelSize.larger
        color: MenuBar.ink
        style: MenuBar.textStyle
        styleColor: MenuBar.textShadow
    }

    component BarText: SText {
        Layout.alignment: Qt.AlignVCenter
        color: MenuBar.ink
        font.pixelSize: Appearance.font.pixelSize.small
        style: MenuBar.textStyle
        styleColor: MenuBar.textShadow
        elide: Text.ElideRight
    }

    component MenuBarItem: BarButton {
        Layout.alignment: Qt.AlignVCenter
    }

    component PeekArea: Item { // Hovering it opens a sidebar. Reaches the screen edges, where the pointer ends up when it's thrown there
        id: peekArea
        required property HoverPeek peek
        height: parent.height
        HoverHandler {
            onHoveredChanged: peekArea.peek.track(peekArea, hovered)
        }
        Component.onDestruction: peek.track(peekArea, false)
    }

    component ResourceValue: RowLayout {
        id: resourceValue
        required property string icon
        required property real value
        required property int threshold
        readonly property bool warning: value * 100 >= threshold
        property bool enabledInOptions: true
        readonly property bool shown: enabledInOptions && (Appearance.appleOptions.menuBarResources || warning)
        visible: shown
        spacing: 2
        StatusIcon {
            name: resourceValue.warning ? "warning" : resourceValue.icon
            filled: resourceValue.warning
            size: Appearance.font.pixelSize.normal
            color: resourceValue.warning ? Appearance.colors.colError : MenuBar.ink
        }
        BarText {
            Layout.preferredWidth: 24 // Three digits
            text: Math.round(resourceValue.value * 100)
            font.pixelSize: Appearance.font.pixelSize.smallie
        }
    }

    Rectangle { // Background
        width: parent.width
        height: MenuBar.clear ? parent.height * 1.4 : parent.height // The shade fades out below the bar, without an edge
        y: Config.options.bar.bottom ? parent.height - height : 0
        color: MenuBar.style === "glass" ? Appearance.glass.menuBar.color : "transparent"
        gradient: MenuBar.style === "glass" ? null : MenuBar.clear ? shade : scrim
        visible: !MenuBar.clear || MenuBar.shade > 0
        Gradient { // Keeps text readable over any wallpaper
            id: scrim
            GradientStop { position: 0; color: ColorUtils.applyAlpha(Appearance.colors.colLayer0Base, 0.62) }
            GradientStop { position: 1; color: ColorUtils.applyAlpha(Appearance.colors.colLayer0Base, 0.36) }
        }
        Gradient {
            id: shade
            readonly property bool flipped: Config.options.bar.bottom
            GradientStop { position: shade.flipped ? 1 : 0; color: ColorUtils.applyAlpha(MenuBar.shadeColor, MenuBar.shade) }
            GradientStop { position: shade.flipped ? 0.42 : 0.58; color: ColorUtils.applyAlpha(MenuBar.shadeColor, MenuBar.shade) }
            GradientStop { position: shade.flipped ? 0 : 1; color: ColorUtils.applyAlpha(MenuBar.shadeColor, 0) }
        }
    }

    FocusedScrollMouseArea { // Left | scroll to change brightness
        id: leftArea
        anchors {
            left: parent.left
            top: parent.top
            bottom: parent.bottom
            right: workspaces.left
        }
        onScrollDown: Brightness.decreaseBrightness()
        onScrollUp: Brightness.increaseBrightness()
        onMovedAway: GlobalStates.osdBrightnessOpen = false
        onPressed: GlobalStates.sidebarLeftPeek.click()

        PeekArea {
            z: 1
            peek: GlobalStates.sidebarLeftPeek
            visible: leftSidebarButton.visible
            width: leftRow.x + leftSidebarButton.x + leftSidebarButton.width + leftRow.spacing / 2
        }

        RowLayout {
            id: leftRow
            anchors {
                fill: parent
                leftMargin: 12
                rightMargin: 16
            }
            spacing: 10

            LeftSidebarButton {
                id: leftSidebarButton
                ownPeek: false
                Layout.alignment: Qt.AlignVCenter
                buttonPadding: 3
                readonly property real center: visible ? leftRow.x + x + width / 2 : -1
                onCenterChanged: GlobalStates.sidebarLeftCenter = center
                Component.onDestruction: GlobalStates.sidebarLeftCenter = -1
                colIcon: MenuBar.ink
            }
            WindowControls {
                readonly property var toplevel: ToplevelManager.activeToplevel?.activated ? ToplevelManager.activeToplevel : null
                Layout.alignment: Qt.AlignVCenter
                Layout.fillHeight: true
                visible: Config.options.windows.menuBarControls && !!toplevel && !WindowActions.hasOwnControls(toplevel.appId)
                    && Hyprland.focusedMonitor?.name === root.screen?.name
                circleSize: 14
                edge: 2
                onCloseRequested: toplevel?.close()
            }
            BarText {
                readonly property string appId: ToplevelManager.activeToplevel?.activated ? ToplevelManager.activeToplevel.appId : ""
                text: appId ? (DesktopEntries.heuristicLookup(appId)?.name ?? appId.split(".").pop()) : Translation.tr("Desktop")
                weight: 700
                Layout.maximumWidth: 220
            }
            BarText {
                Layout.fillWidth: true
                visible: !root.compact
                text: ToplevelManager.activeToplevel?.activated ? ToplevelManager.activeToplevel.title : ""
                color: MenuBar.subtleInk
            }
        }
    }

    AppleWorkspaces {
        id: workspaces
        anchors.verticalCenter: parent.verticalCenter
        // Centered, but gives way when the status items need the room, so the clock never gets pushed off the screen
        x: Math.round(Math.max(0, Math.min((parent.width - width) / 2, parent.width - statusRow.implicitWidth - 24 - width)))
    }

    FocusedScrollMouseArea { // Right | scroll to change volume
        id: rightArea
        anchors {
            left: workspaces.right
            right: parent.right
            top: parent.top
            bottom: parent.bottom
        }
        onScrollDown: Audio.decrementVolume()
        onScrollUp: Audio.incrementVolume()
        onMovedAway: GlobalStates.osdVolumeOpen = false
        onPressed: GlobalStates.sidebarRightPeek.click()

        PeekArea {
            z: 1
            peek: GlobalStates.sidebarRightPeek
            x: statusRow.x + controlCenter.x - statusRow.spacing / 2
            width: controlCenter.width + statusRow.spacing
        }
        PeekArea { // The corner
            z: 1
            peek: GlobalStates.sidebarRightPeek
            x: statusRow.x + clock.x + clock.width
            width: parent.width - x
        }

        RowLayout {
            id: statusRow
            anchors {
                right: parent.right
                top: parent.top
                bottom: parent.bottom
                rightMargin: 8
            }
            spacing: 8

            MenuBarItem { // Now playing. Middle click: play/pause, right click: next
                id: media
                readonly property MprisPlayer player: MprisController.activePlayer
                visible: Appearance.appleOptions.menuBarPlayer && !root.compact && (player?.trackTitle ?? "").length > 0
                Layout.maximumWidth: 140
                Layout.minimumWidth: 60
                toggled: GlobalStates.mediaControlsOpen
                // Only the focused screen's bar reports, the player opens there
                readonly property bool reports: visible && Hyprland.focusedMonitor?.name === root.screen?.name
                readonly property real center: rightArea.x + statusRow.x + x + width / 2
                onCenterChanged: if (reports) GlobalStates.mediaControlsCenter = center
                onReportsChanged: GlobalStates.mediaControlsCenter = reports ? center : -1
                readonly property var screen: root.screen
                readonly property bool peeks: hovered && visible
                onPeeksChanged: GlobalStates.mediaControlsPeek.track(media, peeks)
                Component.onDestruction: {
                    GlobalStates.mediaControlsCenter = -1;
                    GlobalStates.mediaControlsPeek.track(media, false);
                }
                label: Translation.tr("Now playing") + (player ? `: ${player.trackTitle}` : "")
                onPressed: GlobalStates.mediaControlsPeek.click()
                onMiddleClicked: player?.togglePlaying()
                onRightClicked: player?.next()
                implicitWidth: mediaRow.implicitWidth + horizontalPadding * 2
                RowLayout {
                    id: mediaRow
                    width: parent.width
                    height: parent.height
                    spacing: 4
                    StatusIcon {
                        name: media.player?.isPlaying ? "music_note" : "pause"
                        size: Appearance.font.pixelSize.normal
                    }
                    BarText {
                        Layout.fillWidth: true
                        text: StringUtils.cleanMusicTitle(media.player?.trackTitle) ?? ""
                        font.pixelSize: Appearance.font.pixelSize.smallie
                    }
                }
            }

            Loader {
                Layout.alignment: Qt.AlignVCenter
                active: Config.options.bar.weather.enable
                visible: active
                sourceComponent: WeatherBar {
                    colText: MenuBar.subtleInk
                }
            }

            MenuBarItem { // System monitor. A click opens the task manager, a right click the small popup if it does not open on hover
                id: monitorButton
                readonly property bool opensOnClick: Config.options.bar.openOn.monitor === "click"
                readonly property bool popupOpen: GlobalStates.systemMonitorOpen && GlobalStates.systemMonitorItem === monitorButton
                function closePopup(): void {
                    if (popupOpen) GlobalStates.systemMonitorOpen = false;
                }
                toggled: opensOnClick && popupOpen
                onOpensOnClickChanged: closePopup()
                onVisibleChanged: closePopup()
                Component.onDestruction: closePopup()
                readonly property bool peeks: hovered && visible
                onPeeksChanged: {
                    if (peeks && !opensOnClick) GlobalStates.systemMonitorItem = monitorButton;
                    GlobalStates.systemMonitorPeek.track(monitorButton, peeks);
                }
                visible: Appearance.appleOptions.menuBarMonitor
                label: Translation.tr("System monitor")
                onClicked: {
                    if (opensOnClick) closePopup();
                    Launch.shell(Config.options.apps.taskManager);
                }
                onRightClicked: {
                    if (!opensOnClick) return;
                    const moves = GlobalStates.systemMonitorOpen && !popupOpen; // From another screen
                    GlobalStates.systemMonitorItem = monitorButton;
                    if (!moves) GlobalStates.systemMonitorPeek.click();
                }
                onMiddleClicked: Launch.shell(Config.options.apps.taskManager)
                Connections {
                    target: GlobalFocusGrab
                    function onDismissed() {
                        monitorButton.closePopup();
                    }
                }
                StatusIcon {
                    height: parent.height
                    name: "monitoring"
                }
                ResourcesPopup {
                    hoverTarget: monitorButton
                    wanted: monitorButton.popupOpen
                    dismissable: monitorButton.opensOnClick
                }
            }

            MouseArea {
                id: resources
                visible: !root.compact && (memoryValue.shown || swapValue.shown || cpuValue.shown)
                Layout.fillHeight: true
                implicitWidth: resourceRow.implicitWidth
                hoverEnabled: !Config.options.bar.tooltips.clickToShow
                cursorShape: Config.options.bar.tooltips.clickToShow ? Qt.PointingHandCursor : Qt.ArrowCursor
                acceptedButtons: Config.options.bar.tooltips.clickToShow ? Qt.LeftButton : Qt.NoButton
                RowLayout {
                    id: resourceRow
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    ResourceValue {
                        id: memoryValue
                        icon: "memory"
                        value: ResourceUsage.memoryUsedPercentage
                        threshold: Config.options.bar.resources.memoryWarningThreshold
                    }
                    ResourceValue {
                        id: swapValue
                        enabledInOptions: Config.options.bar.resources.alwaysShowSwap && value > 0
                        icon: "swap_horiz"
                        value: ResourceUsage.swapUsedPercentage
                        threshold: Config.options.bar.resources.swapWarningThreshold
                    }
                    ResourceValue {
                        id: cpuValue
                        enabledInOptions: Config.options.bar.resources.alwaysShowCpu
                        icon: "speed"
                        value: ResourceUsage.cpuUsage
                        threshold: Config.options.bar.resources.cpuWarningThreshold
                    }
                }
                ResourcesPopup {
                    hoverTarget: resources
                }
            }

            SysTray {
                readonly property bool inBar: Appearance.appleOptions.menuBarTray
                readonly property int maxInBar: 5 // The rest goes behind the arrow
                // The menu bar has its own network and Bluetooth icons
                readonly property list<var> apps: [...TrayService.pinnedItems, ...TrayService.unpinnedItems].filter(i => !["nm-applet", "blueman"].includes(i.id))
                visible: !root.compact && apps.length > 0
                Layout.fillHeight: true
                showSeparator: false
                colTint: ColorUtils.transparentize(MenuBar.ink, MenuBar.clear ? 0.45 : 0.9)
                colIcon: MenuBar.clear ? MenuBar.ink : Appearance.colors.colOnLayer2
                pinnedItems: inBar ? apps.slice(0, maxInBar) : []
                unpinnedItems: inBar ? apps.slice(maxInBar) : apps
                invertSide: Config.options.bar.bottom
            }

            UtilButtons {
                colIcon: MenuBar.clear ? MenuBar.ink : Appearance.colors.colOnLayer2
                visible: Appearance.appleOptions.menuBarTools && Config.options.bar.verbose && !root.compact
                Layout.alignment: Qt.AlignVCenter
            }

            MouseArea { // Battery
                id: battery
                visible: Battery.available
                Layout.fillHeight: true
                implicitWidth: batteryRow.implicitWidth
                hoverEnabled: !Config.options.bar.tooltips.clickToShow
                cursorShape: Config.options.bar.tooltips.clickToShow ? Qt.PointingHandCursor : Qt.ArrowCursor
                acceptedButtons: Config.options.bar.tooltips.clickToShow ? Qt.LeftButton : Qt.NoButton
                readonly property bool low: Battery.percentage <= Config.options.battery.low / 100 && !Battery.isCharging
                readonly property color fillColor: low ? Appearance.colors.colError : Battery.isCharging ? Appearance.m3colors.m3success : MenuBar.ink
                RowLayout {
                    id: batteryRow
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    BarText {
                        text: `${Math.round(Battery.percentage * 100)}%`
                        font.pixelSize: Appearance.font.pixelSize.smallie
                    }
                    Item {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 27
                        implicitHeight: 13
                        Rectangle {
                            id: batteryBody
                            width: 24
                            height: parent.height
                            radius: 4
                            color: "transparent"
                            border.width: 1
                            border.color: ColorUtils.transparentize(MenuBar.ink, 0.45)
                            Rectangle {
                                x: 2
                                y: 2
                                width: Math.max(2, (parent.width - 4) * Battery.percentage)
                                height: parent.height - 4
                                radius: 2
                                color: battery.fillColor
                            }
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 25
                            width: 2
                            height: 5
                            radius: 1
                            color: batteryBody.border.color
                        }
                        SIcon {
                            visible: Battery.isCharging
                            anchors.centerIn: batteryBody
                            name: "bolt"
                            filled: true
                            size: 14
                            style: Text.Outline
                            styleColor: MenuBar.clear ? MenuBar.shadeColor : Appearance.colors.colLayer0Base
                            color: MenuBar.ink
                        }
                    }
                }
                BatteryPopup {
                    hoverTarget: battery
                }
            }

            MenuBarItem { // Control Center
                id: controlCenter
                toggled: GlobalStates.sidebarRightOpen
                label: Translation.tr("Control center")
                onPressed: GlobalStates.sidebarRightPeek.click()
                readonly property real inset: rightArea.width - statusRow.x - x - width / 2
                onInsetChanged: GlobalStates.sidebarRightInset = inset
                Component.onDestruction: GlobalStates.sidebarRightInset = -1
                implicitWidth: statusIcons.implicitWidth + horizontalPadding * 2
                RowLayout {
                    id: statusIcons
                    height: parent.height
                    spacing: 10
                    StatusIcon {
                        visible: Audio.sink?.audio?.muted ?? false
                        name: "volume_off"
                    }
                    StatusIcon {
                        visible: Audio.source?.audio?.muted ?? false
                        name: "mic_off"
                    }
                    HyprlandXkbIndicator {
                        Layout.alignment: Qt.AlignVCenter
                        color: MenuBar.ink
                    }
                    StatusIcon {
                        name: Network.materialSymbol
                    }
                    StatusIcon {
                        visible: BluetoothStatus.enabled
                        name: BluetoothStatus.connected ? "bluetooth_connected" : "bluetooth"
                    }
                    StatusIcon {
                        visible: Notifications.silent || Notifications.unread > 0
                        name: Notifications.silent ? "notifications_paused" : "notifications_unread"
                    }
                }
            }

            MenuBarItem { // Clock
                id: clock
                Layout.leftMargin: -horizontalPadding // The text stays where it was without a capsule
                label: clockText.text
                onPressed: GlobalStates.sidebarRightPeek.click()
                BarText {
                    id: clockText
                    anchors.verticalCenter: parent.verticalCenter
                    text: Config.options.bar.verbose ? `${DateTime.longDate}  ${DateTime.time}` : DateTime.time
                    weight: 550
                }
            }
        }
    }
}
