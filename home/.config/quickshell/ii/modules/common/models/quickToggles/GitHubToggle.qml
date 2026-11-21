import QtQuick
import qs.services

QuickToggleModel {
    signal openMenu()
    readonly property string login: GitHubAccounts.active?.login ?? ""
    readonly property bool failed: GitHubAccounts.installed && GitHubAccounts.error !== ""

    name: "GitHub"
    statusText: GitHubAccounts.busyCommand === "switch" ? Translation.tr("Switching…")
        : failed ? Translation.tr("Action failed")
        : !GitHubAccounts.installed ? Translation.tr("gh not found")
        : !GitHubAccounts.loaded ? Translation.tr("Checking…")
        : GitHubAccounts.active?.state === "invalid" ? Translation.tr("Sign in again")
        : login || Translation.tr("Sign in")
    tooltipText: Translation.tr("%1 | Right-click to show the accounts").arg(failed ? GitHubAccounts.error : login ? `GitHub: ${login}` : Translation.tr("GitHub accounts"))
    icon: GitHubAccounts.busyCommand === "switch" ? "sync" : failed ? "error" : "switch_account"

    toggled: GitHubAccounts.active !== null && GitHubAccounts.active.state !== "invalid"
    mainAction: () => {
        if (GitHubAccounts.busy || (GitHubAccounts.installed && !GitHubAccounts.loaded)) return;
        if (GitHubAccounts.canSwitch) GitHubAccounts.switchToNext();
        else if (GitHubAccounts.accounts.length > 1) openMenu(); // The others have to sign in again
        else GitHubAccounts.openSettings();
    }
    hasMenu: true
}
