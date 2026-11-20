pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import Qt5Compat.GraphicalEffects
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.kit

SControl {
    id: root
    property color tint: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.9) // Over a monochrome icon
    required property SystemTrayItem item
    readonly property bool containsMouse: hovered
    readonly property bool targetMenuOpen: menu.item?.isOpen ?? false

    signal menuOpened(qsWindow: var)
    signal menuClosed()

    acceptedButtons: Qt.LeftButton | Qt.RightButton
    focusable: false
    label: TrayService.getTooltipForItem(item)
    implicitWidth: 20
    implicitHeight: 24
    plate: Rectangle {
        parent: root
        anchors.centerIn: parent
        width: 26
        height: 24
        radius: Theme.radius.small
        color: Qt.alpha(MenuBar.ink, root.targetMenuOpen ? 0.18 : root.down ? 0.22 : root.hovered ? 0.12 : 0)
        Behavior on color { enabled: !root.down; SFade {} }
    }
    onClicked: {
        // Локальна правка: із misc:focus_on_activate=false програма лише просить уваги, і вікно
        // на іншому воркспейсі не показується. focus-launch ловить цей запит і перемикає на вікно;
        // активацію трохи відкладаємо, щоб він встиг підключитися до подій Hyprland.
        Quickshell.execDetached([`${Quickshell.env("HOME")}/.local/bin/focus-launch`, ".", "--", "true"]);
        activateDelay.restart();
    }
    onRightClicked: if (item.hasMenu) menu.active = true
    Timer {
        id: activateDelay
        interval: 150
        onTriggered: root.item.activate()
    }

    Loader { // The menu of the app is asked for only when it is wanted
        id: menu
        active: false
        sourceComponent: SysTrayMenu {
            id: trayMenu
            trayItemMenuHandle: root.item.menu
            trayItemId: root.item.id
            label: root.label
            onOpened: {
                GlobalStates.closePopups("");
                root.menuOpened(null);
            }
            onClosed: root.menuClosed()
            onRequestChanged: if (request === null) Qt.callLater(() => menu.active = false)
            property Timer filled: Timer { // The answer of the app takes a moment, an empty menu would jump
                running: true
                interval: 20
                repeat: true
                property int left: 20
                onTriggered: {
                    if (trayMenu.items.length < 3 && left-- > 0) return;
                    stop();
                    trayMenu.open(root, "below");
                }
            }
        }
    }

    IconImage {
        id: trayIcon
        visible: !Config.options.tray.monochromeIcons
        source: root.item.icon
        anchors.centerIn: parent
        implicitSize: 20
    }

    Loader {
        active: Config.options.tray.monochromeIcons
        anchors.fill: trayIcon
        sourceComponent: Item {
            Desaturate {
                id: desaturatedIcon
                visible: false // There's already color overlay
                anchors.fill: parent
                source: trayIcon
                desaturation: 0.8 // 1.0 means fully grayscale
            }
            ColorOverlay {
                anchors.fill: desaturatedIcon
                source: desaturatedIcon
                color: root.tint
            }
        }
    }

    PopupToolTip {
        text: root.label
        extraVisibleCondition: root.hovered && !root.targetMenuOpen
        alternativeVisibleCondition: extraVisibleCondition
        anchorEdges: (!Config.options.bar.bottom && !Config.options.bar.vertical) ? Edges.Bottom : Edges.Top
    }
}
