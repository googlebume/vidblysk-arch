pragma ComponentBehavior: Bound
import qs.kit
import qs.services
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight
import QtQuick
import QtQuick.Layouts
import Quickshell

WindowDialog {
    id: root
    backgroundHeight: 360

    DialogHeader {
        text: Translation.tr("GitHub accounts")
        working: !GitHubAccounts.loaded && GitHubAccounts.installed
    }
    DialogListFrame {
        StyledListView {
            id: list
            anchors.fill: parent
            clip: true
            spacing: 0
            animateAppearance: false
            model: ScriptModel {
                values: GitHubAccounts.accounts
                objectProp: "login"
            }
            delegate: DialogRow {
                required property var modelData
                readonly property bool invalid: modelData.state === "invalid"
                icon: "account_circle"
                title: modelData.login
                working: GitHubAccounts.busyLogin === modelData.login
                status: working ? Translation.tr("Switching…") : invalid ? Translation.tr("Click to sign in again") : modelData.active ? Translation.tr("Active") : modelData.email
                statusColor: invalid ? Theme.destructive : Theme.label2
                selected: modelData.active
                mark: modelData.active ? "check" : invalid ? "login" : ""
                markColor: modelData.active ? Theme.accent : Theme.label2
                // An account that has to sign in again is never switched to silently
                onClicked: {
                    if (invalid) GitHubAccounts.openSettings();
                    else if (!modelData.active) GitHubAccounts.switchTo(modelData.login);
                }
            }
        }
        SContentUnavailable {
            anchors.fill: parent
            visible: GitHubAccounts.accounts.length === 0
            icon: "account_circle"
            title: !GitHubAccounts.installed ? Translation.tr("Cannot find gh (GitHub CLI)")
                : GitHubAccounts.loaded ? Translation.tr("There are no accounts. Add one in the settings.") : Translation.tr("Checking accounts…")
        }
    }
    SText {
        Layout.fillWidth: true
        visible: text !== ""
        wrapMode: Text.WordWrap
        style: "subheadline"
        color: Theme.destructive
        text: GitHubAccounts.error
    }
    DialogButtons {
        text: Translation.tr("Settings…")
        onDetails: GitHubAccounts.openSettings()
        onDone: root.dismiss()
    }
}
