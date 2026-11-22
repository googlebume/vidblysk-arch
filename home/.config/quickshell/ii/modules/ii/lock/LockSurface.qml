import QtQuick
import QtQuick.Layouts
import qs.kit
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.panels.lock
import qs.modules.ii.bar as Bar
import Quickshell
import Quickshell.Services.SystemTray

MouseArea {
    id: root
    required property LockContext context
    property bool active: false
    readonly property bool requirePasswordToPower: Config.options.lock.security.requirePasswordToPower

    // Force focus on entry
    function forceFieldFocus() {
        passwordBox.forceActiveFocus();
    }
    function unlock(alsoInhibitIdle: bool): void {
        if (!root.context.unlockInProgress) root.context.tryUnlock(alsoInhibitIdle);
    }
    Connections {
        target: context
        function onShouldReFocus() {
            forceFieldFocus();
        }
    }
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton
    onPressed: mouse => {
        forceFieldFocus();
    }
    onPositionChanged: mouse => {
        forceFieldFocus();
    }

    // Toolbar appearing animation
    property real toolbarScale: 0.9
    property real toolbarOpacity: 0
    Behavior on toolbarScale { SSpring { dampingFraction: 0.8; epsilon: 0.001 } }
    Behavior on toolbarOpacity { NumberAnimation { duration: Theme.duration(160) } }

    // Init
    Component.onCompleted: {
        forceFieldFocus();
        toolbarScale = 1;
        toolbarOpacity = 1;
    }

    // Key presses
    property bool ctrlHeld: false
    Keys.onPressed: event => {
        root.context.resetClearTimer();
        if (event.key === Qt.Key_Control) {
            root.ctrlHeld = true;
        }
        if (event.key === Qt.Key_Escape) { // Esc to clear
            root.context.currentText = "";
        } 
        forceFieldFocus();
    }
    Keys.onReleased: event => {
        if (event.key === Qt.Key_Control) {
            root.ctrlHeld = false;
        }
        forceFieldFocus();
    }

    // Main toolbar: password box
    Toolbar {
        id: mainIsland
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: 72
        }

        scale: root.toolbarScale
        opacity: root.toolbarOpacity

        // Fingerprint
        Loader {
            Layout.leftMargin: 10
            Layout.rightMargin: 6
            Layout.alignment: Qt.AlignVCenter
            active: root.context.fingerprintsConfigured
            visible: active

            sourceComponent: SIcon {
                name: "fingerprint"
                filled: true
                size: 24
                color: Theme.label2
            }
        }

        SSecureField {
            id: passwordBox
            readonly property bool failed: GlobalStates.screenUnlockFailed && text === ""
            Layout.preferredWidth: 220
            Layout.alignment: Qt.AlignVCenter
            textFieldStyle: "plain" // The toolbar is the capsule
            controlSize: "large"
            reservesMessage: false // No room below, a wrong password is said in the field
            title: Translation.tr("Password")
            prompt: failed ? Translation.tr("Incorrect password") : Translation.tr("Enter the password")
            leadingItems: SIcon { // Never without a width: the kit does not lay out an empty row again
                width: passwordBox.failed ? 18 : 1
                opacity: passwordBox.failed ? 1 : 0
                name: "error"
                filled: true
                size: 18
                color: Theme.destructive
                Accessible.ignored: !passwordBox.failed
                Accessible.role: Accessible.AlertMessage
                Accessible.name: Translation.tr("Incorrect password")
            }

            // Read only, not disabled: the focus stays for the next try
            readOnly: root.context.unlockInProgress
            working: root.context.unlockInProgress

            // Synchronizing (across monitors) and unlocking
            onTextChanged: root.context.currentText = text
            onSubmitted: root.unlock(root.ctrlHeld)
            onKeyPressed: root.context.resetClearTimer()
            Connections {
                target: root.context
                function onCurrentTextChanged() {
                    passwordBox.text = root.context.currentText;
                }
            }
            Connections { // The field selects its text when the focus comes back, the next letter would replace the password
                target: passwordBox.input
                function onActiveFocusChanged() {
                    if (passwordBox.input.activeFocus) passwordBox.input.cursorPosition = passwordBox.input.length;
                }
            }

            SShake {
                id: no
                target: mainIsland
            }
            Connections {
                target: GlobalStates
                function onScreenUnlockFailedChanged() {
                    if (GlobalStates.screenUnlockFailed) no.start();
                }
            }
        }

        RoundButton {
            isDefault: true
            enabled: !root.context.unlockInProgress
            label: Translation.tr("Unlock")
            icon: root.context.targetAction === LockContext.ActionEnum.Poweroff ? "power_settings_new"
                : root.context.targetAction === LockContext.ActionEnum.Reboot ? "restart_alt"
                : root.ctrlHeld ? "coffee" : "arrow_right_alt"
            onTriggered: root.unlock(false)
        }
    }

    // Left toolbar
    Toolbar {
        id: leftIsland
        anchors {
            right: mainIsland.left
            top: mainIsland.top
            bottom: mainIsland.bottom
            rightMargin: 10
        }
        scale: root.toolbarScale
        opacity: root.toolbarOpacity

        // Username
        IconAndTextPair {
            Layout.leftMargin: 8
            icon: "account_circle"
            text: SystemInfo.username
        }

        // Keyboard layout (Xkb)
        IconAndTextPair {
            icon: "keyboard_alt"
            text: HyprlandXkb.currentLayoutCode
        }

        // Keyboard layout (Fcitx)
        Bar.SysTray {
            Layout.rightMargin: 10
            Layout.alignment: Qt.AlignVCenter
            showSeparator: false
            showOverflowMenu: false
            pinnedItems: SystemTray.items.values.filter(i => i.id == "Fcitx")
            visible: pinnedItems.length > 0
        }
    }

    // Right toolbar
    Toolbar {
        id: rightIsland
        anchors {
            left: mainIsland.right
            top: mainIsland.top
            bottom: mainIsland.bottom
            leftMargin: 10
        }

        scale: root.toolbarScale
        opacity: root.toolbarOpacity

        IconAndTextPair {
            visible: Battery.available
            icon: Battery.isCharging ? "bolt" : "battery_android_full"
            text: Math.round(Battery.percentage * 100)
            color: (Battery.isLow && !Battery.isCharging) ? Theme.destructive : Theme.label2
        }

        RoundButton {
            icon: "dark_mode"
            label: Translation.tr("Sleep")
            onTriggered: Session.suspend()
        }
        PasswordGuardedButton {
            icon: "power_settings_new"
            label: Translation.tr("Shut down")
            targetAction: LockContext.ActionEnum.Poweroff
        }
        PasswordGuardedButton {
            icon: "restart_alt"
            label: Translation.tr("Restart")
            targetAction: LockContext.ActionEnum.Reboot
        }
    }

    component RoundButton: SButton {
        Layout.preferredWidth: 40
        Layout.preferredHeight: 40
        controlSize: "large"
        borderShape: "circle"
        focusable: false // The keyboard belongs to the password
    }

    component PasswordGuardedButton: RoundButton {
        id: guardedBtn
        required property var targetAction
        intent: "destructive"

        toggled: root.context.targetAction === guardedBtn.targetAction

        onTriggered: {
            if (!root.requirePasswordToPower) {
                root.context.unlocked(guardedBtn.targetAction);
                return;
            }
            if (root.context.targetAction === guardedBtn.targetAction) {
                root.context.resetTargetAction();
            } else {
                root.context.targetAction = guardedBtn.targetAction;
                root.context.shouldReFocus();
            }
        }
    }

    component IconAndTextPair: Row {
        id: pair
        required property string icon
        required property string text
        property color color: Theme.label2

        spacing: 6
        Layout.alignment: Qt.AlignVCenter
        Layout.leftMargin: 10
        Layout.rightMargin: 10

        SIcon {
            anchors.verticalCenter: parent.verticalCenter
            name: pair.icon
            filled: true
            size: 20
            color: pair.color
        }
        SText {
            anchors.verticalCenter: parent.verticalCenter
            text: pair.text
            color: pair.color
        }
    }
}
