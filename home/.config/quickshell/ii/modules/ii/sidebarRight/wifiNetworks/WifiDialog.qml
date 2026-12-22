import qs
import qs.services
import qs.services.network
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight
import QtQuick
import QtQuick.Layouts
import Quickshell

WindowDialog {
    id: root
    backgroundHeight: 600

    RowLayout {
        WindowDialogTitle {
            Layout.fillWidth: true
            text: Translation.tr("Connect to Wi-Fi")
        }
        Loader {
            active: Appearance.apple && Network.wifiScanning
            visible: active
            sourceComponent: MaterialLoadingIndicator {
                implicitSize: 26
            }
        }
    }
    WindowDialogSeparator {
        visible: !Appearance.apple && !Network.wifiScanning
    }
    StyledIndeterminateProgressBar {
        visible: !Appearance.apple && Network.wifiScanning
        Layout.fillWidth: true
        Layout.topMargin: -8
        Layout.bottomMargin: -8
        Layout.leftMargin: -Appearance.rounding.large
        Layout.rightMargin: -Appearance.rounding.large
    }
    DialogListFrame {
        ListView {
            anchors.fill: parent

            clip: true
            spacing: 0

            model: ScriptModel {
                values: Network.friendlyWifiNetworks
            }
            delegate: WifiNetworkItem {
                required property WifiAccessPoint modelData
                wifiNetwork: modelData
                width: ListView.view.width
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
                Launch.shell(`${Network.ethernet ? Config.options.apps.networkEthernet : Config.options.apps.network}`);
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