import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth

import qs.modules.ii.sidebarRight.quickToggles
import qs.modules.ii.sidebarRight.quickToggles.classicStyle

import qs.modules.ii.sidebarRight.bluetoothDevices
import qs.modules.ii.sidebarRight.githubAccounts
import qs.modules.ii.sidebarRight.nightLight
import qs.modules.ii.sidebarRight.volumeMixer
import qs.modules.ii.sidebarRight.wifiNetworks

Item {
    id: root
    property int sidebarWidth: Appearance.sizes.sidebarWidth
    property int sidebarPadding: 10
    property string dialog: "" // audioOutput, audioInput, bluetooth, nightLight, wifi, github. Empty: none
    property bool editMode: false

    Connections {
        target: GlobalStates
        function onSidebarRightOpenChanged() {
            if (!GlobalStates.sidebarRightOpen) {
                root.dialog = "";
                root.editMode = false;
            }
        }
    }

    implicitHeight: sidebarRightBackground.implicitHeight
    implicitWidth: sidebarRightBackground.implicitWidth

    readonly property alias flow: flow
    StyledRectangularShadow {
        target: sidebarRightBackground
        visible: !flow.on
    }
    PanelFlow {
        id: flow
        target: sidebarRightBackground
        kind: "sidebar"
        depth: Appearance.sizes.elevationMargin / 2 // Or the window would cut the shadow
        shown: GlobalStates.sidebarRightOpen
        color: Appearance.glass.rightSidebar.color
        edge: Config.options.bar.vertical ? "right" : Config.options.bar.bottom ? "bottom" : "top"
        at: Config.options.bar.vertical || GlobalStates.sidebarRightInset < 0 ? -1 : root.width + Appearance.sizes.hyprlandGapsOut - GlobalStates.sidebarRightInset
    }
    Rectangle {
        id: sidebarRightBackground

        anchors.fill: parent
        implicitHeight: parent.height - Appearance.sizes.hyprlandGapsOut * 2
        implicitWidth: sidebarWidth - Appearance.sizes.hyprlandGapsOut * 2
        color: flow.on ? "transparent" : Appearance.glass.rightSidebar.color
        layer.enabled: flow.moving
        layer.smooth: true
        opacity: flow.contentOpacity
        transform: flow.contentTransform
        border.width: flow.on ? 0 : 1
        border.color: Appearance.colors.colLayer0Border
        radius: Appearance.rounding.screenRounding - Appearance.sizes.hyprlandGapsOut + 1

        GlassRim {}

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: sidebarPadding
            spacing: sidebarPadding

            SystemButtonRow {
                Layout.fillHeight: false
                Layout.fillWidth: true
                Layout.topMargin: 5
                Layout.bottomMargin: 0
            }

            Loader {
                id: slidersLoader
                Layout.fillWidth: true
                visible: active
                active: {
                    const configQuickSliders = Config.options.sidebar.quickSliders
                    if (!configQuickSliders.enable) return false
                    if (!configQuickSliders.showMic && !configQuickSliders.showVolume && !configQuickSliders.showBrightness) return false;
                    return true;
                }
                sourceComponent: QuickSliders {
                    outerRadius: sidebarRightBackground.radius
                    gap: root.sidebarPadding
                }
            }

            LoaderedQuickPanelImplementation {
                styleName: "classic"
                sourceComponent: ClassicQuickPanel {}
            }

            LoaderedQuickPanelImplementation {
                styleName: "android"
                sourceComponent: AndroidQuickPanel {
                    editMode: root.editMode
                }
            }

            CenterWidgetGroup {
                opacity: height < 60 ? 0 : 1 // No room for it, e.g. while the toggles are edited on a small screen
                enabled: opacity > 0
                Layout.alignment: Qt.AlignHCenter
                Layout.fillHeight: true
                Layout.fillWidth: true
            }

            BottomWidgetGroup {
                Layout.alignment: Qt.AlignHCenter
                Layout.fillHeight: false
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                outerRadius: sidebarRightBackground.radius
                gap: root.sidebarPadding
            }
        }
    }

    ToggleDialog {
        name: "audioOutput"
        sourceComponent: VolumeDialog {
            isSink: true
        }
    }

    ToggleDialog {
        name: "audioInput"
        sourceComponent: VolumeDialog {
            isSink: false
        }
    }

    ToggleDialog {
        name: "bluetooth"
        sourceComponent: BluetoothDialog {}
        onShownChanged: {
            const adapter = Bluetooth.defaultAdapter;
            if (!adapter) return;
            if (shown) adapter.enabled = true;
            adapter.discovering = shown;
        }
    }

    ToggleDialog {
        name: "nightLight"
        sourceComponent: NightLightDialog {}
    }

    ToggleDialog {
        name: "wifi"
        sourceComponent: WifiDialog {}
        onShownChanged: {
            if (!shown) return;
            Network.enableWifi();
            Network.rescanWifi();
        }
    }

    ToggleDialog {
        name: "github"
        sourceComponent: GitHubDialog {}
    }

    component ToggleDialog: Loader {
        id: toggleDialogLoader
        required property string name
        readonly property bool shown: root.dialog === name
        anchors.fill: parent

        PointHandler { // Only watches. A dialog opens while the button is down or by its release, which comes here first
            id: press
            property bool now: false
            acceptedButtons: Qt.AllButtons
            onActiveChanged: {
                if (active) now = true;
                else Qt.callLater(() => now = active);
            }
        }
        function place(): void {
            item.abrupt = !shown && !GlobalStates.sidebarRightOpen;
            if (shown) item.from = press.now ? press.point.position : Qt.point(-1, -1);
        }
        onShownChanged: {
            if (item) place();
            if (item) item.show = shown; // Still loaded if the panel closed with the dialog open
            else if (shown) toggleDialogLoader.active = true;
        }
        active: shown
        onActiveChanged: {
            if (active) {
                place();
                item.show = true;
                item.forceActiveFocus();
            }
        }
        Connections {
            target: toggleDialogLoader.item
            function onDismiss() {
                if (toggleDialogLoader.shown) root.dialog = "";
            }
            function onVisibleChanged() {
                if (!toggleDialogLoader.item.visible && !toggleDialogLoader.shown) toggleDialogLoader.active = false;
            }
        }
    }

    component LoaderedQuickPanelImplementation: Loader {
        id: quickPanelImplLoader
        required property string styleName
        z: root.editMode ? 1 : 0 // A dragged tile stays above the rest
        Layout.alignment: item?.Layout.alignment ?? Qt.AlignHCenter
        Layout.fillWidth: item?.Layout.fillWidth ?? false
        visible: active
        active: Config.options.sidebar.quickToggles.style === styleName
        Connections {
            target: quickPanelImplLoader.item
            function onOpenDialog(name: string): void { root.dialog = name; }
        }
    }

    component SystemButton: QuickToggleButton {
        implicitWidth: 34
        implicitHeight: 34
    }

    component SystemButtonRow: Item {
        implicitHeight: bed.height

        Row {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            CustomIcon {
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: width
                source: SystemInfo.distroIcon
                colorize: true
                color: Theme.label
            }
            SText {
                anchors.verticalCenter: parent.verticalCenter
                level: "secondary"
                text: Translation.tr("On for %1").arg(DateTime.uptime)
            }
        }

        SHull {
            id: bed
            anchors.right: parent.right
            width: buttons.implicitWidth + 6
            height: buttons.implicitHeight + 6
            radius: height / 2
            rim: Theme.dark ? 0.3 : 0.5
            borderWidth: Theme.increaseContrast ? 1 : 0
            borderColor: Theme.controlBorder
        }
        Row {
            id: buttons
            readonly property Item hull: bed
            anchors.centerIn: bed
            spacing: 2

            SystemButton {
                toggled: root.editMode
                visible: Config.options.sidebar.quickToggles.style === "android"
                buttonIcon: "edit"
                intent: "change"
                onClicked: root.editMode = !root.editMode
                toolTip: Translation.tr("Change the quick settings") + (root.editMode ? "\n" + Translation.tr("Drag a tile to add, move or remove it") + "\n" + Translation.tr("Drag the right edge of a tile to change its size") : "")
            }
            SystemButton {
                buttonIcon: "restart_alt"
                intent: "change"
                onClicked: {
                    Quickshell.execDetached(["hyprctl", "reload"]);
                    Quickshell.reload(true);
                }
                toolTip: Translation.tr("Reload Hyprland and Quickshell")
            }
            SystemButton {
                buttonIcon: "settings"
                onClicked: {
                    GlobalStates.sidebarRightOpen = false;
                    Quickshell.execDetached([`${Directories.scriptPath}/settings.sh`]);
                }
                toolTip: Translation.tr("Settings")
            }
            SystemButton {
                buttonIcon: "power_settings_new"
                intent: "destructive"
                onClicked: GlobalStates.sessionOpen = true
                toolTip: Translation.tr("Session")
            }
        }
    }
}
