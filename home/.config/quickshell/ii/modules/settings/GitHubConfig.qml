pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.kit

ContentPage {
    id: page
    forceWidth: true
    property string editing: "" // Login of the open account
    property bool askingToken: false

    Component.onCompleted: {
        GitHubAccounts.clearError();
        GitHubAccounts.refresh();
    }
    Connections {
        target: GitHubAccounts
        function onTokenAccepted() { page.askingToken = false; }
    }

    component ErrorText: StyledText {
        Layout.fillWidth: true
        visible: text !== ""
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        font.pixelSize: Appearance.font.pixelSize.smaller
        color: Appearance.colors.colError
    }

    ContentSection {
        title: Translation.tr("Accounts")
        icon: "switch_account"
        Repeater {
            model: ScriptModel {
                values: GitHubAccounts.accounts
                objectProp: "login"
            }
            DeviceRow {
                id: row
                required property var modelData
                required property int index
                readonly property string login: modelData.login
                readonly property bool invalid: modelData.state === "invalid"
                readonly property bool open: page.editing === login
                readonly property bool working: GitHubAccounts.busyLogin === login
                active: modelData.active
                icon: "person"
                name: login
                error: invalid
                status: working && GitHubAccounts.busyCommand === "switch" ? Translation.tr("Switching…")
                    : working && GitHubAccounts.busyCommand === "logout" ? Translation.tr("Signing out…")
                    : invalid ? Translation.tr("The session is not valid. Sign in again.")
                    : (active ? Translation.tr("Active") : Translation.tr("Not active"))
                        + (modelData.state === "unknown" ? Translation.tr(", not checked: no connection") : "")
                        + (modelData.email ? Translation.tr(", commits as %1").arg(modelData.email) : "")

                SButton {
                    visible: !row.active || row.invalid
                    enabled: !GitHubAccounts.busy && !(row.invalid && GitHubAccounts.signingIn)
                    text: row.invalid ? Translation.tr("Sign in") : Translation.tr("Use this account")
                    onTriggered: row.invalid ? GitHubAccounts.signIn() : GitHubAccounts.switchTo(row.login)
                }
                SButton {
                    text: row.open ? Translation.tr("Collapse") : Translation.tr("Edit…")
                    intent: row.open ? "" : "change"
                    onTriggered: page.editing = row.open ? "" : row.login
                }

                below: [
                    ErrorText {
                        text: GitHubAccounts.errorLogin === row.login ? GitHubAccounts.error : ""
                    },
                    SettingsNote {
                        Layout.leftMargin: 0
                        visible: row.modelData.plain
                        text: Translation.tr("The keyring is not available. gh keeps the token of this account in a plain file")
                    },
                    Loader {
                        Layout.fillWidth: true
                        active: row.open
                        visible: active
                        sourceComponent: editor
                    }
                ]

                Component {
                    id: editor
                    ColumnLayout {
                        id: form
                        // One property each: they only change with the value, so a refresh keeps what is being typed
                        readonly property string savedName: row.modelData.name
                        readonly property string savedEmail: row.modelData.email
                        readonly property string savedKey: row.modelData.key
                        readonly property var keyOptions: ["", ...new Set([...GitHubAccounts.keys, ...(savedKey ? [savedKey] : [])])]
                        property string key: savedKey
                        readonly property bool changed: nameField.text !== savedName || emailField.text !== savedEmail || key !== savedKey
                        readonly property var sharedWith: key ? GitHubAccounts.accounts.find(a => a.login !== row.login && a.key === key) : null
                        spacing: 8

                        onSavedNameChanged: nameField.text = savedName // Typing drops a binding
                        onSavedEmailChanged: emailField.text = savedEmail
                        readonly property real fieldWidth: Math.min(300, width * 0.62)

                        SLabeledContent {
                            Layout.fillWidth: true
                            title: Translation.tr("Name in commits")
                            STextField {
                                id: nameField
                                width: form.fieldWidth
                                title: Translation.tr("Name in commits")
                                prompt: " " // The label is on the left
                                Component.onCompleted: text = form.savedName
                            }
                        }
                        SLabeledContent {
                            Layout.fillWidth: true
                            title: Translation.tr("Email in commits")
                            STextField {
                                id: emailField
                                width: form.fieldWidth
                                title: Translation.tr("Email in commits")
                                prompt: " "
                                inputMethodHints: Qt.ImhEmailCharactersOnly
                                Component.onCompleted: text = form.savedEmail
                            }
                        }
                        Connections {
                            target: GitHubAccounts
                            function onEmailFound(login, email) {
                                if (login === row.login) emailField.text = email;
                            }
                        }
                        SButton {
                            Layout.alignment: Qt.AlignRight
                            enabled: !GitHubAccounts.busy
                            text: Translation.tr("Use the GitHub noreply address")
                            onTriggered: GitHubAccounts.findEmail(row.login)
                        }
                        SettingsNote {
                            Layout.leftMargin: 0
                            text: nameField.text && emailField.text ? Translation.tr("Repositories that have their own name and email do not change")
                                : Translation.tr("Empty fields do not change the git settings. Now: %1, %2").arg(GitHubAccounts.gitName || Translation.tr("no name")).arg(GitHubAccounts.gitEmail || Translation.tr("no email"))
                        }
                        SLabeledContent {
                            Layout.fillWidth: true
                            title: Translation.tr("SSH key")
                            SettingsMenu {
                                width: form.fieldWidth
                                title: Translation.tr("SSH key")
                                choices: form.keyOptions.map(key => ({ displayName: key || Translation.tr("Default key"), value: key }))
                                current: form.keyOptions.indexOf(form.key)
                                onPicked: index => form.key = form.keyOptions[index]
                            }
                        }
                        SettingsNote {
                            Layout.leftMargin: 0
                            text: !form.key ? Translation.tr("Without a custom key, repositories at git@github.com use the default key for all accounts")
                                : form.sharedWith ? Translation.tr("%1 already uses this key. GitHub lets only one account use a key.").arg(form.sharedWith.login)
                                : Translation.tr("Add the public part of the key to this account on GitHub")
                        }
                        RowLayout {
                            spacing: 6
                            ConfirmButton {
                                enabled: !GitHubAccounts.busy
                                buttonRole: "destructive"
                                text: Translation.tr("Sign out")
                                question: Translation.tr("Sign out of “%1”?").arg(row.login)
                                details: Translation.tr("gh will delete the token of this account from this computer.")
                                onConfirmed: GitHubAccounts.signOut(row.login)
                            }
                            SButton {
                                visible: GitHubAccounts.accounts.length > 2 && row.index > 0 // The order the tile goes through
                                enabled: !GitHubAccounts.busy
                                text: Translation.tr("Move up")
                                onTriggered: GitHubAccounts.moveUp(row.login)
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                            SButton {
                                buttonStyle: "borderedProminent"
                                working: row.working && GitHubAccounts.busyCommand === "set"
                                enabled: form.changed && !GitHubAccounts.busy || working
                                text: Translation.tr("Save")
                                onTriggered: GitHubAccounts.save(row.login, nameField.text, emailField.text, form.key)
                            }
                        }
                    }
                }
            }
        }
        SettingsWait {
            visible: GitHubAccounts.installed && !GitHubAccounts.loaded && GitHubAccounts.accounts.length === 0
            text: Translation.tr("Checking accounts…")
        }
        SContentUnavailable {
            visible: GitHubAccounts.accounts.length === 0 && (GitHubAccounts.loaded || !GitHubAccounts.installed)
            Layout.fillWidth: true
            icon: GitHubAccounts.installed ? "person_off" : "error"
            title: GitHubAccounts.installed ? Translation.tr("No accounts") : "GitHub CLI"
            description: GitHubAccounts.installed ? "" : Translation.tr("Cannot find gh (GitHub CLI). Install the github-cli package and open this page again.")
        }
    }

    ContentSection {
        visible: GitHubAccounts.installed
        title: Translation.tr("Add account")
        icon: "person_add"

        ColumnLayout { // Browser
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 8
            visible: GitHubAccounts.signingIn

            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: Appearance.colors.colOnLayer1
                text: GitHubAccounts.finishing ? Translation.tr("Saving the sign-in…")
                    : GitHubAccounts.code ? Translation.tr("Enter this code on the GitHub page in the browser. Make sure that you use the correct account there.")
                    : Translation.tr("Getting a code…")
            }
            StyledText {
                visible: GitHubAccounts.code !== "" && !GitHubAccounts.finishing
                Layout.alignment: Qt.AlignHCenter
                Accessible.name: Translation.tr("Code: %1").arg(GitHubAccounts.code)
                font.family: Appearance.font.family.monospace
                font.pixelSize: 34
                font.letterSpacing: 3
                color: Appearance.colors.colOnLayer1
                text: GitHubAccounts.code
            }
            RowLayout {
                visible: !GitHubAccounts.finishing
                Layout.alignment: Qt.AlignRight
                spacing: 6
                SButton {
                    text: Translation.tr("Cancel")
                    onTriggered: GitHubAccounts.cancelSignIn()
                }
                SButton {
                    visible: GitHubAccounts.code !== ""
                    text: Translation.tr("Open the page again")
                    onTriggered: Launch.open(GitHubAccounts.codeUrl)
                }
                SCopyButton {
                    visible: GitHubAccounts.code !== ""
                    buttonStyle: "borderedProminent"
                    text: Translation.tr("Copy code")
                    value: GitHubAccounts.code
                }
            }
        }
        ColumnLayout { // Token
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 8
            visible: page.askingToken && !GitHubAccounts.signingIn
            onVisibleChanged: {
                tokenField.text = "";
                if (visible) tokenField.forceActiveFocus();
            }

            SSecureField {
                id: tokenField
                Layout.fillWidth: true
                enabled: !GitHubAccounts.busy
                title: Translation.tr("Token")
                Keys.onEscapePressed: page.askingToken = false
                onSubmitted: {
                    if (!text || GitHubAccounts.busy) return;
                    GitHubAccounts.signInWithToken(text);
                    text = "";
                }
            }
            SettingsNote {
                Layout.leftMargin: 0
                text: Translation.tr("A classic token with the repo, read:org and gist scopes. Only gh keeps it, in the keyring.")
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 6
                SButton {
                    text: Translation.tr("Cancel")
                    onTriggered: page.askingToken = false
                }
                SButton {
                    buttonStyle: "borderedProminent"
                    working: GitHubAccounts.busyCommand === "login-token"
                    enabled: tokenField.text.length > 0 && !GitHubAccounts.busy || working
                    text: Translation.tr("Sign in")
                    onTriggered: tokenField.submit()
                }
            }
        }
        RowLayout {
            visible: !GitHubAccounts.signingIn && !page.askingToken
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 6
            SButton {
                buttonStyle: "borderedProminent"
                enabled: !GitHubAccounts.busy
                text: Translation.tr("Sign in with the browser")
                onTriggered: GitHubAccounts.signIn()
            }
            SButton {
                enabled: !GitHubAccounts.busy
                text: Translation.tr("Sign in with a token…")
                onTriggered: page.askingToken = true
            }
        }
        ErrorText {
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            text: GitHubAccounts.errorLogin === "" ? GitHubAccounts.error : ""
        }
        SettingsNote {
            text: GitHubAccounts.notice
        }
    }
    SettingsNote {
        text: Translation.tr("When you change the account, the gh account, the git name and email, and the SSH key all change. Addresses with https://github.com also use this account. Only gh keeps the tokens.")
    }
}
