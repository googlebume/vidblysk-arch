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
        title: "Акаунти"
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
                status: working && GitHubAccounts.busyCommand === "switch" ? "Перемикаю…"
                    : working && GitHubAccounts.busyCommand === "logout" ? "Виходжу…"
                    : invalid ? "Сеанс недійсний, увійдіть знову"
                    : (active ? "Активний" : "Не активний")
                        + (modelData.state === "unknown" ? ", стан не перевірено: немає зв'язку" : "")
                        + (modelData.email ? `, коміти як ${modelData.email}` : "")

                DialogButton {
                    visible: !row.active || row.invalid
                    enabled: !GitHubAccounts.busy && !(row.invalid && GitHubAccounts.signingIn)
                    buttonText: row.invalid ? "Увійти" : "Зробити активним"
                    onClicked: row.invalid ? GitHubAccounts.signIn() : GitHubAccounts.switchTo(row.login)
                }
                DialogButton {
                    buttonText: row.open ? "Згорнути" : "Змінити…"
                    onClicked: page.editing = row.open ? "" : row.login
                }

                below: [
                    ErrorText {
                        text: GitHubAccounts.errorLogin === row.login ? GitHubAccounts.error : ""
                    },
                    SettingsNote {
                        Layout.leftMargin: 0
                        visible: row.modelData.plain
                        text: "Сховище ключів недоступне: gh зберіг токен цього акаунта у звичайному файлі"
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
                            placeholderText: "Ім'я в комітах"
                            text: form.savedName
                        }
                        MaterialTextField {
                            id: emailField
                            Layout.fillWidth: true
                            placeholderText: "Пошта в комітах"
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
                            buttonText: "Підставити службову адресу GitHub"
                            onClicked: GitHubAccounts.findEmail(row.login)
                        }
                        SettingsNote {
                            Layout.leftMargin: 0
                            text: nameField.text && emailField.text ? "Репозиторії з власними іменем і поштою лишаються при своїх"
                                : `Порожні поля не змінюють налаштувань git. Зараз там: ${GitHubAccounts.gitName || "без імені"}, ${GitHubAccounts.gitEmail || "без пошти"}`
                        }
                        RowLayout {
                            spacing: 10
                            StyledText {
                                text: "Ключ SSH"
                                color: Appearance.colors.colOnSecondaryContainer
                            }
                            StyledComboBox {
                                id: keyBox
                                Accessible.name: "Ключ SSH"
                                model: form.keyOptions.map(key => key || "Типовий ключ")
                                onActivated: index => form.key = form.keyOptions[index]
                                onModelChanged: currentIndex = Math.max(0, form.keyOptions.indexOf(form.key))
                            }
                        }
                        SettingsNote {
                            Layout.leftMargin: 0
                            text: !form.key ? "Без власного ключа репозиторії з адресою git@github.com і далі працюватимуть під типовим ключем, хоч який акаунт активний"
                                : form.sharedWith ? `Цей ключ уже вибрано для ${form.sharedWith.login}. GitHub прив'язує ключ лише до одного акаунта`
                                : "Відкриту частину ключа треба додати до цього акаунта на GitHub"
                        }
                        RowLayout {
                            spacing: 6
                            DialogButton {
                                enabled: !GitHubAccounts.busy
                                colText: Appearance.colors.colError
                                buttonText: row.confirmSignOut ? "Точно вийти?" : "Вийти"
                                onClicked: {
                                    if (row.confirmSignOut) GitHubAccounts.signOut(row.login);
                                    row.confirmSignOut = !row.confirmSignOut;
                                }
                                onActiveFocusChanged: if (!activeFocus) row.confirmSignOut = false
                            }
                            DialogButton {
                                visible: GitHubAccounts.accounts.length > 2 && row.index > 0 // The order the tile goes through
                                enabled: !GitHubAccounts.busy
                                buttonText: "Вище у списку"
                                onClicked: GitHubAccounts.moveUp(row.login)
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                            DialogButton {
                                primary: true
                                enabled: form.changed && !GitHubAccounts.busy
                                buttonText: row.working && GitHubAccounts.busyCommand === "set" ? "Зберігаю…" : "Зберегти"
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
            text: !GitHubAccounts.installed ? "Програму gh (GitHub CLI) не знайдено. Установіть пакет github-cli і відкрийте цю сторінку знову"
                : GitHubAccounts.loaded ? "Ще немає жодного акаунта" : "Перевіряю акаунти…"
        }
    }

    ContentSection {
        visible: GitHubAccounts.installed
        title: "Додати акаунт"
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
                text: GitHubAccounts.finishing ? "Зберігаю вхід…"
                    : GitHubAccounts.code ? "Введіть цей код на сторінці GitHub, що відкрилася в браузері. Перевірте, що там увійшли в потрібний акаунт"
                    : "Отримую код…"
            }
            StyledText {
                visible: GitHubAccounts.code !== "" && !GitHubAccounts.finishing
                Layout.alignment: Qt.AlignHCenter
                Accessible.name: `Код: ${GitHubAccounts.code}`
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
                    buttonText: "Скасувати"
                    onClicked: GitHubAccounts.cancelSignIn()
                }
                DialogButton {
                    visible: GitHubAccounts.code !== ""
                    buttonText: "Відкрити сторінку ще раз"
                    onClicked: Launch.open(GitHubAccounts.codeUrl)
                }
                DialogButton {
                    visible: GitHubAccounts.code !== ""
                    primary: true
                    buttonText: Quickshell.clipboardText === GitHubAccounts.code ? "Скопійовано" : "Скопіювати код"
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
                placeholderText: "Токен"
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
                text: "Класичний токен із правами repo, read:org і gist. Його зберігає лише gh у сховищі ключів"
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 6
                DialogButton {
                    buttonText: "Скасувати"
                    onClicked: page.askingToken = false
                }
                DialogButton {
                    primary: true
                    enabled: tokenField.text.length > 0 && !GitHubAccounts.busy
                    buttonText: GitHubAccounts.busyCommand === "login-token" ? "Перевіряю…" : "Увійти"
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
                buttonText: "Увійти через браузер"
                onClicked: GitHubAccounts.signIn()
            }
            DialogButton {
                enabled: !GitHubAccounts.busy
                buttonText: "Увійти з токеном…"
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
        text: "Перемикання змінює разом акаунт gh (ним користуються й адреси https://github.com), ім'я та пошту в git і ключ SSH. Токени зберігає лише gh"
    }
}
