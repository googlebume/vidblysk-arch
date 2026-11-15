import QtQuick

/** A custom control with .accessibilityAdjustableAction: stars. To a screen reader it is one slider "3 of 5". */
SControl {
    id: root
    // The accessibility bridge of Qt reads these four names
    property int value: 3
    property int minimumValue: 0
    property int maximumValue: 5
    property int stepSize: 1
    signal edited(int value)
    readonly property real star: Math.round(26 * Math.max(1, Theme.textScale))
    readonly property int under: Math.max(1, Math.min(maximumValue, Math.ceil(pressPoint.x / star)))
    readonly property int shown: down && !byKeyboard ? under : value // A press shows what the release will set
    function set(v: int): void { const c = Math.max(minimumValue, Math.min(maximumValue, v)); if (c === value) return; Theme.write(root, "value", c); edited(c); }

    label: Theme.tr("Оцінка")
    role: Accessible.Slider
    Accessible.description: Theme.tr("%1 з %2").arg(value).arg(maximumValue)
    Accessible.onIncreaseAction: set(value + 1)
    Accessible.onDecreaseAction: set(value - 1)
    implicitWidth: star * maximumValue
    implicitHeight: star
    onClicked: if (!byKeyboard) set(under === value ? under - 1 : under) // The same star again takes it off
    Keys.onPressed: event => {
        const to = { [Qt.Key_Left]: value - 1, [Qt.Key_Down]: value - 1, [Qt.Key_Right]: value + 1, [Qt.Key_Up]: value + 1, [Qt.Key_Home]: 0, [Qt.Key_End]: maximumValue }[event.key]
            ?? (/^[0-9]$/.test(event.text) ? Number(event.text) : undefined);
        if (to === undefined) return;
        event.accepted = true;
        set(to);
    }
    Row {
        Repeater {
            model: root.maximumValue
            SIcon {
                required property int index
                width: root.star; height: root.star
                name: "star"; size: root.star - 3
                filled: index < root.shown
                color: index < root.shown ? Theme.accent : Theme.label3
                scale: root.down && index < root.shown && !Theme.reduceMotion ? 1.12 : 1
                Behavior on scale { SSpring { response: 0.25; dampingFraction: 0.55; epsilon: 0.001 } }
            }
        }
    }
    Rectangle { anchors.fill: parent; radius: Theme.radius.small; color: "transparent"; SFocusRing { shown: root.focusVisible } }
}
