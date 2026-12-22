import qs.modules.common.models.quickToggles
import qs.modules.common.widgets
import QtQuick

QuickToggleButton {
    id: root
    signal openMenu()
    readonly property GitHubToggle toggleModel: GitHubToggle {
        onOpenMenu: root.openMenu()
    }
    toggled: toggleModel.toggled
    buttonIcon: toggleModel.icon
    Accessible.name: `${toggleModel.name}: ${toggleModel.statusText}`
    onClicked: toggleModel.mainAction()
    altAction: () => root.openMenu()
    StyledToolTip {
        text: root.toggleModel.tooltipText
    }
}
