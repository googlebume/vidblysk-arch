import qs.modules.common.models.quickToggles
import QtQuick

AndroidQuickToggleButton {
    id: root
    bodyOpensMenu: false // A click anywhere switches the account
    Accessible.name: `${name}: ${statusText}`
    Keys.onMenuPressed: root.openMenu()

    toggleModel: GitHubToggle {
        onOpenMenu: root.openMenu()
    }
}
