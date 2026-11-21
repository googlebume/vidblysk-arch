import qs.kit
import QtQuick
import QtQuick.Layouts

import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.models.quickToggles
import qs.modules.ii.sidebarRight.quickToggles.classicStyle

AbstractQuickPanel {
    id: root
    Layout.alignment: Qt.AlignHCenter
    implicitWidth: buttons.implicitWidth + buttons.x * 2
    implicitHeight: buttons.implicitHeight + buttons.y * 2

    SHull {
        id: bed
        anchors.fill: parent
        radius: height / 2
        rim: Theme.dark ? 0.3 : 0.5
        borderWidth: Theme.increaseContrast ? 1 : 0
        borderColor: Theme.controlBorder
    }
    Row {
        id: buttons
        readonly property Item hull: bed
        x: 4
        y: 4
        spacing: 4

        Toggle {
            model: NetworkToggle {}
            altAction: () => root.openDialog("wifi")
        }
        Toggle {
            model: BluetoothToggle {}
            altAction: () => root.openDialog("bluetooth")
        }
        Toggle {
            model: NightLightToggle {}
            altAction: () => Config.options.light.night.automatic = !Config.options.light.night.automatic
            toolTip: Translation.tr("Night light | Right-click to turn automatic mode on or off")
        }
        Toggle { model: GameModeToggle {} }
        Toggle { model: IdleInhibitorToggle {} }
        Toggle {
            model: EasyEffectsToggle {}
            buttonIcon: "instant_mix"
        }
        Toggle {
            id: warp
            model: CloudflareWarpToggle {}
            buttonIcon: ""
            CustomIcon {
                source: "cloudflare-dns-symbolic"
                anchors.centerIn: parent
                width: 16
                height: 16
                colorize: true
                color: warp.ink
            }
        }
        Toggle {
            model: GitHubToggle { onOpenMenu: root.openDialog("github") }
            altAction: () => root.openDialog("github")
        }
    }

    component Toggle: QuickToggleButton {
        required property QuickToggleModel model
        visible: model.available
        toggled: model.toggled
        buttonIcon: model.icon
        toolTip: model.tooltipText
        altAction: model.altAction
        onClicked: model.mainAction()
    }
}
