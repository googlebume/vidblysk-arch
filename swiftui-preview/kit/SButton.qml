import QtQuick

/**
 * Button. The reference component: others follow its order of states.
 * buttonStyle: automatic/bordered, borderedProminent, borderless, plain, link, glass, glassProminent, accessoryBar (a fill only under the pointer)
 */
SControl {
    id: root
    property string text
    property string icon // Material Symbols name
    property string iconPosition: "leading" // leading, trailing, top
    property string buttonStyle: "bordered"
    property string buttonRole: "" // "", destructive, cancel, confirm, close
    property string borderShape: "automatic" // automatic, capsule, roundedRectangle, circle
    property bool working: false // Keeps its size, shows a spinner, ignores clicks
    property bool repeats: false // .buttonRepeatBehavior(.enabled)
    property bool toggled: false // ToggleStyle.button
    property bool isDefault: false // .keyboardShortcut(.defaultAction)
    property Item backdrop: null // For glass
    property real padding: m.padding // At the sides
    property real fontSize: m.font
    property real iconSize: m.icon
    property Component iconView: null // Own picture instead of `icon`
    signal triggered

    readonly property bool glass: buttonStyle === "glass" || buttonStyle === "glassProminent"
    readonly property bool prominent: buttonStyle === "borderedProminent" || buttonStyle === "glassProminent" || isDefault || toggled
    readonly property bool quiet: buttonStyle === "accessoryBar" && !prominent
    readonly property bool drawn: icon !== "" || iconView !== null
    readonly property bool bare: buttonStyle === "borderless" || buttonStyle === "plain" || buttonStyle === "link"
    readonly property color mainColor: buttonRole === "destructive" ? Theme.destructive : tint
    readonly property bool iconOnly: drawn && text === ""
    readonly property real radius: borderShape === "circle" || borderShape === "capsule" || (borderShape === "automatic" && glass) ? height / 2
        : Math.min(m.radius, height / 2)
    readonly property color ink: bare ? (buttonStyle === "plain" && buttonRole === "" ? Theme.label : buttonStyle === "link" ? Theme.link : buttonStyle === "borderless" && buttonRole === "" && !toggled ? Theme.label2 : mainColor)
        : prominent && enabled ? Theme.onColor(mainColor) : buttonRole === "destructive" && !(down && tells) ? Theme.destructive : Theme.label // Red on the red light of the press could not be read

    label: text || icon
    intent: repeats ? "" : Theme.intentOf(icon, buttonRole) // One that repeats is a stepper: its minus deletes nothing
    pressColor: prominent ? "transparent" : Theme.intentColor(intent) // Those have their color already
    enabled: true
    implicitHeight: bare ? Math.max(content.implicitHeight, m.height - 6) : iconPosition === "top" ? content.implicitHeight + 12 : m.height
    implicitWidth: borderShape === "circle" || (iconOnly && !bare) ? implicitHeight : content.implicitWidth + (bare ? 0 : padding * 2)
    cursorShape: working ? Qt.ArrowCursor : Qt.PointingHandCursor
    onClicked: if (!working && !repeater.fired) triggered()
    onPressed: repeater.fired = false
    Timer {
        id: repeater
        property bool fired: false
        interval: fired ? 70 : 400
        repeat: true
        running: root.repeats && root.down
        onTriggered: { fired = true; root.triggered(); }
    }

    plate: glass ? glassPlate : bare ? null : plate
    scale: down && bare && !Theme.reduceMotion ? 0.97 : 1 // Those without a plate have nothing to flow
    Behavior on scale { SSpring { response: 0.3; dampingFraction: 0.55; epsilon: 0.001 } }

    property Item glassPlate: null
    Loader {
        active: root.glass
        sourceComponent: SGlass {
            anchors.fill: parent
            radius: root.radius
            backdrop: root.backdrop
            tint: root.prominent ? root.mainColor : "transparent"
            blurRadius: 14
        }
        onLoaded: { item.parent = root; root.glassPlate = item as Item; } // SLiquid wants a direct child
    }
    Rectangle {
        id: plate
        anchors.fill: parent
        radius: root.radius
        color: {
            if (root.bare) return root.down && (root.buttonStyle === "borderless" || root.tells) ? root.pressFill(Theme.fill2) : "transparent";
            if (root.glass) return root.down && root.tells ? root.pressFill("transparent") : root.hovered ? Qt.rgba(1, 1, 1, 0.09) : "transparent";
            if (root.prominent && root.enabled) return Theme.mix(root.mainColor, Theme.dark ? "#ffffff" : "#000000", root.down ? 0.2 : root.hovered ? 0.08 : 0);
            return root.down ? root.pressFill(Theme.fillPressed) : root.hovered ? Theme.fillHover : root.quiet ? Qt.alpha(Theme.fill, 0) : Theme.fill;
        }
        border.width: Theme.increaseContrast && !root.bare && (!root.quiet || root.hovered || root.down) ? 1 : 0
        border.color: Theme.controlBorder
        Behavior on color { enabled: !root.down; SFade {} } // A press shows at once and eases out
        SGlassRim { visible: !root.bare && !root.glass && !root.quiet && root.enabled && !Theme.increaseContrast; radius: root.radius; strength: root.prominent ? 0.55 : Theme.dark ? 0.3 : 0.45 }
        SFocusRing { shown: root.focusVisible; targetRadius: root.radius }
    }
    Grid {
        id: content
        anchors.centerIn: parent
        columns: root.iconPosition === "top" || !root.drawn || root.text === "" ? 1 : 2 // A column of a hidden item still takes its spacing
        layoutDirection: root.iconPosition === "trailing" ? Qt.RightToLeft : Qt.LeftToRight
        columnSpacing: root.m.gap
        rowSpacing: 2
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        opacity: root.working ? 0 : root.down && root.bare ? 0.55 : 1
        SIcon { visible: root.icon !== "" && root.iconView === null; name: root.icon; size: root.iconSize; color: root.ink; filled: root.toggled }
        Loader { active: root.iconView !== null; visible: active; sourceComponent: root.iconView }
        SText {
            visible: root.text !== ""
            text: root.text
            color: root.ink
            font.pixelSize: root.fontSize
            font.weight: root.prominent ? 600 : 500
            font.underline: root.buttonStyle === "link" && root.hovered
        }
    }
    SSpinner { anchors.centerIn: parent; visible: root.working; size: root.m.icon; color: root.ink }
}
