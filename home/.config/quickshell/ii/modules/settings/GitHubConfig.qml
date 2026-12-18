pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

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
                property bool confirmSignOut: false
                active: modelData.active
                icon: "person"
                name: login
                error: invalid
                status: working && GitHubAccounts.busyCommand === "switch" ? Translation.tr("Switching…")
                    : working && GitHubAccounts.busyCommand === "logout" ? Translation.tr("Signing out…")
                    : invalid ? Translation.tr("The session is no longer valid, sign in again")
                    : (active ? Translation.tr("Active") : Translation.tr("Not active"))
                        + (modelData.state === "unknown" ? Translation.tr(", not checked: no connection") : "")
                        + (modelData.email ? Translation.tr(", commits as %1").arg(modelData.email) : "")

                DialogButton {
                    visible: !row.active || row.invalid
                    enabled: !GitHubAccounts.busy && !(row.invalid && GitHubAccounts.signingIn)
                    buttonText: row.invalid ? Translation.tr("Sign in") : Translation.tr("Make active")
                    onClicked: row.invalid ? GitHubAccounts.signIn() : GitHubAccounts.switchTo(row.login)
                }
                DialogButton {
                    buttonText: row.open ? Translation.tr("Collapse") : Translation.tr("Edit…")
                    onClicked: page.editing = row.open ? "" : row.login
                }

                below: [
                    ErrorText {
                        text: GitHubAccounts.errorLogin === row.login ? GitHubAccounts.error : ""
                    },
                    SettingsNote {
                        Layout.leftMargin: 0
                        visible: row.modelData.plain
                        text: Translation.tr("The keyring is unavailable: gh has stored the token of this account in a plain file")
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

                        MaterialTextField {
                            id: nameField
                            Layout.fillWidth: true
                            placeholderText: Translation.tr("Name in commits")
                            text: form.savedName
                        }
                        MaterialTextField {
                            id: emailField
                            Layout.fillWidth: true
                            placeholderText: Translation.tr("Email in commits")
                            inputMethodHints: Qt.ImhEmailCharactersOnly
                            text: form.savedEmail
                        }
                        Connections {
                            target: GitHubAccounts
                            function onEmailFound(login, email) {
                                if (login === row.login) emailField.text = email;
                            }
                        }
                        DialogButton {
                            Layout.alignment: Qt.AlignRight
                            enabled: !GitHubAccounts.busy
                            buttonText: Translation.tr("Use the GitHub noreply address")
                            onClicked: GitHubAccounts.findEmail(row.login)
                        }
                        SettingsNote {
                            Layout.leftMargin: 0
                            text: nameField.text && emailField.text ? Translation.tr("Repositories with their own name and email keep them")
                                : Translation.tr("Empty fields leave the git settings as they are. Now: %1, %2").arg(GitHubAccounts.gitName || Translation.tr("no name")).arg(GitHubAccounts.gitEmail || Translation.tr("no email"))
                        }
                        RowLayout {
                            spacing: 10
                            StyledText {
                                text: Translation.tr("SSH key")
                                color: Appearance.colors.colOnSecondaryContainer
                            }
                            StyledComboBox {
                                id: keyBox
                                Accessible.name: Translation.tr("SSH key")
                                model: form.keyOptions.map(key => key || Translation.tr("Default key"))
                                onActivated: index => form.key = form.keyOptions[index]
                                onModelChanged: currentIndex = Math.max(0, form.keyOptions.indexOf(form.key))
                            }
                        }
                        SettingsNote {
                            Layout.leftMargin: 0
                            text: !form.key ? Translation.tr("Without a key of its own, repositories at git@github.com keep using the default key, whichever account is active")
                                : form.sharedWith ? Translation.tr("This key is already chosen for %1. GitHub ties a key to one account only").arg(form.sharedWith.login)
                                : Translation.tr("The public part of the key has to be added to this account on GitHub")
                        }
                        RowLayout {
                            spacing: 6
                            DialogButton {
                                enabled: !GitHubAccounts.busy
                                colText: Appearance.colors.colError
                                buttonText: row.confirmSignOut ? Translation.tr("Really sign out?") : Translation.tr("Sign out")
                                onClicked: {
                                    if (row.confirmSignOut) GitHubAccounts.signOut(row.login);
                                    row.confirmSignOut = !row.confirmSignOut;
                                }
                                onActiveFocusChanged: if (!activeFocus) row.confirmSignOut = false
                            }
                            DialogButton {
                                visible: GitHubAccounts.accounts.length > 2 && row.index > 0 // The order the tile goes through
                                enabled: !GitHubAccounts.busy
                                buttonText: Translation.tr("Move up")
                                onClicked: GitHubAccounts.moveUp(row.login)
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                            DialogButton {
                                primary: true
                                enabled: form.changed && !GitHubAccounts.busy
                                buttonText: row.working && GitHubAccounts.busyCommand === "set" ? Translation.tr("Saving…") : Translation.tr("Save")
                                onClicked: GitHubAccounts.save(row.login, nameField.text, emailField.text, form.key)
                            }
                        }
                    }
                }
            }
        }
        StyledText {
            visible: GitHubAccounts.accounts.length === 0
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            color: Appearance.colors.colSubtext
            text: !GitHubAccounts.installed ? Translation.tr("gh (GitHub CLI) was not found. Install the github-cli package and open this page again")
                : GitHubAccounts.loaded ? Translation.tr("No accounts yet") : Translation.tr("Checking accounts…")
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
                    : GitHubAccounts.code ? Translation.tr("Enter this code on the GitHub page that opened in the browser. Make sure the right account is signed in there")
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
                DialogButton {
                    buttonText: Translation.tr("Cancel")
                    onClicked: GitHubAccounts.cancelSignIn()
                }
                DialogButton {
                    visible: GitHubAccounts.code !== ""
                    buttonText: Translation.tr("Open the page again")
                    onClicked: Launch.open(GitHubAccounts.codeUrl)
                }
                DialogButton {
                    visible: GitHubAccounts.code !== ""
                    primary: true
                    buttonText: Quickshell.clipboardText === GitHubAccounts.code ? Translation.tr("Copied") : Translation.tr("Copy code")
                    onClicked: Quickshell.clipboardText = GitHubAccounts.code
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
                tokenField.clear();
                if (visible) tokenField.forceActiveFocus();
            }

            MaterialTextField {
                id: tokenField
                Layout.fillWidth: true
                enabled: !GitHubAccounts.busy
                placeholderText: Translation.tr("Token")
                echoMode: TextInput.Password
                inputMethodHints: Qt.ImhSensitiveData
                Keys.onEscapePressed: page.askingToken = false
                onAccepted: {
                    if (!text || GitHubAccounts.busy) return;
                    GitHubAccounts.signInWithToken(text);
                    clear();
                }
            }
            SettingsNote {
                Layout.leftMargin: 0
                text: Translation.tr("A classic token with the repo, read:org and gist scopes. Only gh stores it, in the keyring")
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 6
                DialogButton {
                    buttonText: Translation.tr("Cancel")
                    onClicked: page.askingToken = false
                }
                DialogButton {
                    primary: true
                    enabled: tokenField.text.length > 0 && !GitHubAccounts.busy
                    buttonText: GitHubAccounts.busyCommand === "login-token" ? Translation.tr("Checking…") : Translation.tr("Sign in")
                    onClicked: tokenField.accepted()
                }
            }
        }
        RowLayout {
            visible: !GitHubAccounts.signingIn && !page.askingToken
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 6
            DialogButton {
                primary: true
                enabled: !GitHubAccounts.busy
                buttonText: Translation.tr("Sign in with the browser")
                onClicked: GitHubAccounts.signIn()
            }
            DialogButton {
                enabled: !GitHubAccounts.busy
                buttonText: Translation.tr("Sign in with a token…")
                onClicked: page.askingToken = true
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
        text: Translation.tr("Switching changes the gh account (also used by https://github.com addresses), the git name and email, and the SSH key together. Only gh stores the tokens")
    }
}
