import QtQuick

/** The body of a button that opens a menu: the same styles and order of states as SButton. `ink` is the color for the content. */
Item {
    id: root
    property string buttonStyle: "bordered" // bordered, borderedProminent, borderless, plain, glass, glassProminent
    property bool down: false
    property bool hovered: false
    property bool focusShown: false
    property color tint: Theme.accent
    property Item backdrop: null
    property real radius: 8
    property bool selected: false // A part of a group that is on
    readonly property bool glass: buttonStyle === "glass" || buttonStyle === "glassProminent"
    readonly property bool prominent: buttonStyle === "borderedProminent" || buttonStyle === "glassProminent" || selected
    readonly property bool bare: buttonStyle === "borderless" || buttonStyle === "plain"
    readonly property color ink: prominent && enabled ? Theme.onColor(tint) : buttonStyle === "borderless" ? Theme.label2 : Theme.label
    readonly property color color: glass ? body.color.a > 0.05 ? body.color : Qt.alpha(Theme.raisedBg, 0.6) : body.color // For SLiquid
    SGlass {
        anchors.fill: parent
        visible: root.glass
        radius: root.radius; backdrop: root.backdrop; blurRadius: 14
        tint: root.prominent ? root.tint : "transparent"
    }
    Rectangle {
        id: body
        anchors.fill: parent
        radius: root.radius
        color: {
            if (root.bare && !root.selected) return root.down ? Theme.fill : root.hovered ? Theme.fill2 : "transparent";
            if (root.glass) return root.down ? Qt.rgba(1, 1, 1, 0.22) : root.hovered ? Qt.rgba(1, 1, 1, 0.09) : "transparent";
            if (root.prominent && root.enabled) return Theme.mix(root.tint, Theme.dark ? "#ffffff" : "#000000", root.down ? 0.2 : root.hovered ? 0.08 : 0);
            return root.down ? Theme.fillPressed : root.hovered ? Theme.fillHover : Theme.fill;
        }
        border.width: Theme.increaseContrast && !root.bare ? 1 : 0
        border.color: Theme.controlBorder
        Behavior on color { enabled: !root.down; SFade {} }
        SGlassRim { visible: !Theme.increaseContrast && parent.color.a > 0.02 && !root.glass; radius: root.radius; strength: root.prominent ? 0.55 : Theme.dark ? 0.3 : 0.45 }
        SFocusRing { shown: root.focusShown; targetRadius: root.radius }
    }
}
