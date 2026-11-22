import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.kit

/** One key. It goes down with the finger and up with it, also when the finger slips off: the press was already sent. */
SControl {
    id: root
    property var keyData
    property string key: keyData.label
    property string type: keyData.keytype
    property var keycode: keyData.keycode
    property string shape: keyData.shape
    property bool isShift: Ydotool.shiftKeys.includes(keycode)
    property bool isBackspace: keycode === 14
    property bool isEnter: keycode === 28
    property real baseWidth: 45
    property real baseHeight: 45
    property real radius: Theme.radius.control
    property var widthMultiplier: ({
        "normal": 1,
        "fn": 1,
        "tab": 1.6,
        "caps": 1.9,
        "shift": 2.5,
        "control": 1.3
    })
    property var heightMultiplier: ({
        "fn": 0.7
    })
    property bool held: false // Ctrl and Alt stay down until the next press
    readonly property bool liquidApart: true // Necks to eight neighbours at once would only look torn
    readonly property bool toggled: isShift ? Ydotool.shiftMode > 0 : held
    readonly property string shownLabel: Ydotool.shiftMode === 2 ? (keyData.labelCaps || keyData.labelShift || key)
        : Ydotool.shiftMode === 1 ? (keyData.labelShift || key) : key

    enabled: shape !== "empty"
    focusable: false // The focus belongs to the window that gets the text
    label: isBackspace ? "Backspace" : isEnter ? "Enter" : shownLabel
    Accessible.checkable: type === "modkey"
    Accessible.checked: toggled
    plate: bed
    implicitWidth: baseWidth * (widthMultiplier[shape] ?? 1)
    implicitHeight: baseHeight * (heightMultiplier[shape] ?? 1)
    Layout.fillWidth: shape === "space" || shape === "expand"

    onPressed: {
        Ydotool.press(keycode);
        if (isShift && Ydotool.shiftMode === 0) Ydotool.shiftMode = 1;
    }
    onReleased: {
        if (type === "normal") {
            Ydotool.release(keycode);
            if (Ydotool.shiftMode === 1) Ydotool.releaseShiftKeys();
        } else if (isShift) {
            if (Ydotool.shiftMode === 1 && !capsLockTimer.hasStarted) {
                capsLockTimer.hasStarted = true;
                capsLockTimer.start();
            } else if (Ydotool.shiftMode === 1 && capsLockTimer.running) {
                Ydotool.shiftMode = 2; // A double press locks it
            } else {
                Ydotool.releaseShiftKeys();
            }
        } else if (type === "modkey") {
            held = !held;
            if (!held) Ydotool.release(keycode);
        }
    }
    Component.onDestruction: if (held || down) Ydotool.release(keycode) // Another layout makes the keys anew

    Connections {
        target: Ydotool
        enabled: root.isShift
        function onShiftModeChanged() {
            if (Ydotool.shiftMode === 0) capsLockTimer.hasStarted = false;
        }
    }
    Timer {
        id: capsLockTimer
        property bool hasStarted: false
        interval: 300
    }

    Rectangle {
        id: bed
        anchors.fill: parent
        visible: root.shape !== "empty"
        radius: Math.min(root.radius, height / 2)
        color: root.toggled ? Theme.accent : root.down ? Theme.fillPressed : root.hovered ? Theme.fillHover : Theme.fill
        border.width: Theme.increaseContrast ? 1 : 0
        border.color: Theme.controlBorder
        Behavior on color { enabled: !root.down; SFade {} }
    }
    SText {
        anchors.centerIn: parent
        visible: !icon.visible
        style: root.shape === "fn" ? "subheadline" : root.shownLabel.length > 1 ? "body" : "title3"
        color: root.toggled ? Theme.accentInk : Theme.label
        text: root.shownLabel
    }
    SIcon {
        id: icon
        anchors.centerIn: parent
        visible: root.isBackspace || root.isEnter
        name: root.isBackspace ? "backspace" : "keyboard_return"
        size: 20
    }
}
