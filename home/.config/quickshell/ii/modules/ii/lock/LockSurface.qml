import QtQuick
import QtQuick.Layouts
import qs.kit
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.common.panels.lock
import qs.modules.ii.bar as Bar
import Quickshell
import Quickshell.Services.SystemTray

/** The bar with the password. HyprlockConfig.qml draws the same one from the same settings: change both together. */
MouseArea {
    id: root
    required property LockContext context
    readonly property var parts: Config.options.lock.bar
    property bool preview: false // Only looked at, in the settings
    readonly property bool requirePasswordToPower: Config.options.lock.security.requirePasswordToPower

    // The bar and the line above it, for the widgets: they stay out of there
    readonly property rect bar: {
        const left = leftIsland.visible ? leftIsland.x : mainIsland.x, end = rightIsland.visible ? rightIsland : mainIsland;
        const top = mainIsland.y - 12 - Math.ceil(Theme.textSize("body") * 1.3);
        return Qt.rect(left, top, end.x + end.width - left, mainIsland.y + mainIsland.height - top);
    }
    Loader { // Only by its path, see there. Below the bar
        anchors.fill: parent
        readonly property bool wanted: root.preview || (Config.options.lock.widgets?.items.length ?? 0) > 0
        onWantedChanged: update()
        Component.onCompleted: update()
        function update(): void { wanted ? setSource(Qt.resolvedUrl("LockBoardLink.qml"), { surface: root }) : source = ""; }
    }

    // Force focus on entry
    function forceFieldFocus() {
        if (!root.preview) passwordBox.forceActiveFocus();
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
            revealButton: false // hyprlock cannot show the password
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
                : root.context.targetAction === LockContext.ActionEnum.Edit ? "edit"
                : root.ctrlHeld ? "coffee" : "arrow_right_alt"
            onTriggered: root.unlock(false)
        }
    }

    SText { // hyprlock has the same lines
        anchors {
            horizontalCenter: mainIsland.horizontalCenter
            bottom: mainIsland.top
            bottomMargin: 12
        }
        visible: text !== ""
        horizontalAlignment: Text.AlignHCenter
        text: [passwordBox.capsLock ? Translation.tr("Caps Lock is on") : "",
            root.context.targetAction === LockContext.ActionEnum.Edit ? Translation.tr("Enter the password to edit the lock screen") : ""].filter(line => line).join("\n")
        color: Theme.label
        Accessible.role: Accessible.AlertMessage
        Accessible.name: text
    }

    // Left toolbar
    Toolbar {
        id: leftIsland
        visible: root.parts.user || root.parts.layout || inputMethod.visible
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
            visible: root.parts.user
            Layout.leftMargin: 8
            icon: "account_circle"
            text: SystemInfo.username
        }

        // Keyboard layout (Xkb)
        IconAndTextPair {
            visible: root.parts.layout
            icon: "keyboard_alt"
            text: HyprlandXkb.currentLayoutCode
            alternatives: HyprlandXkb.layoutCodes
        }

        // Keyboard layout (Fcitx)
        Loader {
            id: inputMethod
            readonly property var items: root.preview ? [] : SystemTray.items.values.filter(i => i.id == "Fcitx")
            Layout.rightMargin: 10
            Layout.alignment: Qt.AlignVCenter
            active: root.parts.layout && items.length > 0
            visible: active
            sourceComponent: Bar.SysTray {
                showSeparator: false
                showOverflowMenu: false
                pinnedItems: inputMethod.items
            }
        }
    }

    // Right toolbar
    Toolbar {
        id: rightIsland
        visible: root.parts.power || root.parts.edit || root.parts.battery && Battery.available
        anchors {
            left: mainIsland.right
            top: mainIsland.top
            bottom: mainIsland.bottom
            leftMargin: 10
        }

        scale: root.toolbarScale
        opacity: root.toolbarOpacity

        IconAndTextPair {
            visible: root.parts.battery && Battery.available
            icon: Battery.isCharging ? "bolt" : "battery_android_full"
            text: Math.round(Battery.percentage * 100)
            alternatives: ["88"]
            color: (Battery.isLow && !Battery.isCharging) ? Theme.destructive : Theme.label2
        }

        PasswordGuardedButton {
            visible: root.parts.edit
            guarded: true // Nothing opens without the password
            icon: "edit"
            intent: "change"
            label: Translation.tr("Edit the lock screen")
            targetAction: LockContext.ActionEnum.Edit
        }
        RoundButton {
            visible: root.parts.power
            icon: "dark_mode"
            label: Translation.tr("Sleep")
            onTriggered: Session.suspend()
        }
        PasswordGuardedButton {
            visible: root.parts.power
            icon: "power_settings_new"
            label: Translation.tr("Shut down")
            targetAction: LockContext.ActionEnum.Poweroff
        }
        PasswordGuardedButton {
            visible: root.parts.power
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
        property bool guarded: root.requirePasswordToPower
        intent: "destructive"

        toggled: root.context.targetAction === guardedBtn.targetAction

        onTriggered: {
            if (!guardedBtn.guarded) {
                root.context.unlocked(guardedBtn.targetAction);
                return;
            }
            if (root.context.targetAction === guardedBtn.targetAction) {
                root.context.resetTargetAction();
            } else {
                root.context.targetAction = guardedBtn.targetAction;
            }
            root.context.shouldReFocus();
        }
    }

    component IconAndTextPair: Row {
        id: pair
        required property string icon
        required property string text
        property color color: Theme.label2
        property var alternatives: [] // Texts that can come here: the bar keeps its width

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
            id: words
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(implicitWidth, ...pair.alternatives.map(text => ruler.advanceWidth(text)))
            horizontalAlignment: Text.AlignHCenter
            text: pair.text
            color: pair.color
            FontMetrics { id: ruler; font: words.font }
        }
    }
}
