import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight
import qs.modules.common.functions
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

WindowDialog {
    id: root
    backgroundHeight: 600

    RowLayout {
        WindowDialogTitle {
            Layout.fillWidth: true
            text: Translation.tr("Bluetooth devices")
        }
        Loader {
            active: Appearance.apple && (Bluetooth.defaultAdapter?.discovering ?? false)
            visible: active
            sourceComponent: MaterialLoadingIndicator {
                implicitSize: 26
            }
        }
    }
    WindowDialogSeparator {
        visible: !Appearance.apple && !(Bluetooth.defaultAdapter?.discovering ?? false)
    }
    StyledIndeterminateProgressBar {
        visible: !Appearance.apple && (Bluetooth.defaultAdapter?.discovering ?? false)
        Layout.fillWidth: true
        Layout.topMargin: -8
        Layout.bottomMargin: -8
        Layout.leftMargin: -Appearance.rounding.large
        Layout.rightMargin: -Appearance.rounding.large
    }
    DialogListFrame {
        StyledListView {
            anchors.fill: parent

            clip: true
            spacing: 0
            animateAppearance: false

            model: ScriptModel {
                values: BluetoothStatus.friendlyDeviceList
            }
            delegate: BluetoothDeviceItem {
                required property BluetoothDevice modelData
                device: modelData
                anchors {
                    left: parent?.left
                    right: parent?.right
                }
            }
        }
    }
    WindowDialogSeparator {
        visible: !Appearance.apple
    }
    WindowDialogButtonRow {
        DialogButton {
            buttonText: Translation.tr("Details")
            onClicked: {
                Launch.shell(`${Config.options.apps.bluetooth}`);
                GlobalStates.sidebarRightOpen = false;
            }
        }

        Item {
            Layout.fillWidth: true
        }

        DialogButton {
            buttonText: Translation.tr("Done")
            primary: true
            onClicked: root.dismiss()
        }
    }
}
