import QtQuick
import qs.services

QuickToggleModel {
    signal openMenu()
    readonly property string login: GitHubAccounts.active?.login ?? ""
    readonly property bool failed: GitHubAccounts.installed && GitHubAccounts.error !== ""

    name: "GitHub"
    statusText: GitHubAccounts.busyCommand === "switch" ? "Перемикаю…"
        : failed ? "Не вдалося"
        : !GitHubAccounts.installed ? "Немає gh"
        : !GitHubAccounts.loaded ? "Перевіряю…"
        : GitHubAccounts.active?.state === "invalid" ? "Потрібен вхід"
        : login || "Увійти"
    tooltipText: (failed ? GitHubAccounts.error : login ? `GitHub: ${login}` : "Акаунти GitHub") + " | Права кнопка: список акаунтів"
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
