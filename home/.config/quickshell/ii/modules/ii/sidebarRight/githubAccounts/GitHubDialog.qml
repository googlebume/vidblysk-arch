pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight
import QtQuick
import QtQuick.Layouts
import Quickshell

WindowDialog {
    id: root
    backgroundHeight: 360

    WindowDialogTitle {
        text: Translation.tr("GitHub accounts")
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
            delegate: DialogListItem {
                id: row
                required property var modelData
                readonly property bool invalid: modelData.state === "invalid"
                readonly property bool busy: GitHubAccounts.busyLogin === modelData.login
                width: list.width
                active: modelData.active
                leftInset: 4
                horizontalPadding: 12
                verticalPadding: 9
                buttonRadius: Appearance.rounding.verysmall
                Accessible.name: `${modelData.login}. ${statusLabel.text}`
                // An account that has to sign in again is never switched to silently
                onClicked: {
                    if (invalid) GitHubAccounts.openSettings();
                    else if (!modelData.active) GitHubAccounts.switchTo(modelData.login);
                }

                contentItem: RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: row.horizontalPadding
                        rightMargin: row.horizontalPadding
                        topMargin: row.verticalPadding
                        bottomMargin: row.verticalPadding
                    }
                    spacing: 10
                    MaterialSymbol {
                        iconSize: Appearance.font.pixelSize.larger
                        text: "account_circle"
                        color: Appearance.colors.colOnSurfaceVariant
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        StyledText {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: row.modelData.login
                            color: Appearance.colors.colOnSurfaceVariant
                        }
                        StyledText {
                            id: statusLabel
                            Layout.fillWidth: true
                            visible: text !== ""
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: row.invalid ? Appearance.colors.colError : Appearance.colors.colSubtext
                            text: row.busy ? Translation.tr("Switching…") : row.invalid ? Translation.tr("Click to sign in again")
                                : row.modelData.active ? Translation.tr("Active") : row.modelData.email
                        }
                    }
                    MaterialSymbol {
                        visible: row.modelData.active || row.invalid
                        iconSize: Appearance.font.pixelSize.larger
                        text: row.modelData.active ? "check" : "login"
                        color: row.modelData.active ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                    }
                }
            }
        }
        StyledText {
            visible: GitHubAccounts.accounts.length === 0
            anchors.centerIn: parent
            width: parent.width - 32
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: Appearance.colors.colSubtext
            text: !GitHubAccounts.installed ? Translation.tr("gh (GitHub CLI) was not found")
                : GitHubAccounts.loaded ? Translation.tr("No accounts yet. Add one in Settings") : Translation.tr("Checking accounts…")
        }
    }
    StyledText {
        Layout.fillWidth: true
        visible: text !== ""
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        font.pixelSize: Appearance.font.pixelSize.smaller
        color: Appearance.colors.colError
        text: GitHubAccounts.error
    }
    WindowDialogButtonRow {
        DialogButton {
            buttonText: Translation.tr("Settings…")
            onClicked: GitHubAccounts.openSettings()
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
