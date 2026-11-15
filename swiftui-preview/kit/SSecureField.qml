import QtQuick

/** SecureField(title, text:). With a button that shows the password and a note about Caps Lock */
STextField {
    id: root
    property bool revealed: false
    property bool revealButton: true
    // Qt does not tell the state of Caps Lock, the letters do: a capital one without Shift means it is on
    property bool capsLock: false
    echoMode: revealed ? TextInput.Normal : TextInput.Password
    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
    reservesMessage: true
    notice: capsLock ? Theme.tr("Caps Lock увімкнено") : ""
    onActiveFocusChanged: if (!activeFocus) { capsLock = false; revealed = false; }
    onEnabledChanged: if (!enabled) revealed = false
    onKeyPressed: event => {
        const c = event.text;
        if (event.key === Qt.Key_CapsLock) { if (capsLock) capsLock = false; }
        else if (c.length === 1 && c.toUpperCase() !== c.toLowerCase() && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)))
            capsLock = (c === c.toUpperCase()) === !(event.modifiers & Qt.ShiftModifier);
    }
    accessories: [
        SIcon {
            anchors.verticalCenter: parent?.verticalCenter
            visible: root.capsLock
            name: "keyboard_capslock_badge"
            size: root.m.icon
            color: Theme.label2
            Accessible.ignored: false
            Accessible.name: Theme.tr("Caps Lock увімкнено")
        },
        SFieldButton {
            anchors.verticalCenter: parent?.verticalCenter
            visible: root.revealButton
            controlSize: root.controlSize
            icon: root.revealed ? "visibility_off" : "visibility"
            label: root.revealed ? Theme.tr("Сховати пароль") : Theme.tr("Показати пароль")
            enabled: root.text !== "" && root.enabled
            reachable: true
            onClicked: root.revealed = !root.revealed
        }
    ]
}
