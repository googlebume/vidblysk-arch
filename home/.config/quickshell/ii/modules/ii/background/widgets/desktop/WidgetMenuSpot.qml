import qs.kit
import QtQuick

/**
 * Marks a button of a WidgetContent that has something to choose from: a right click, or a long press on `control`, opens WidgetMenu beside it.
 * Lies over the button and draws nothing. The right click itself is taken by WidgetLayer, also from a disabled button.
 * After a long press the button still tells `clicked`: its handler looks at `held` first.
 */
Item {
    id: root
    required property Item widget // The WidgetContent
    property string kind // Of WidgetMenuContent, "": there is nothing to choose
    property SControl control: null
    property bool held: false
    readonly property bool wanted: kind !== "" && widget !== null && !widget.sample && !widget.readOnly
    function tell(): void { // By a list of its own each time, as WidgetVivid
        if (!widget) return;
        const others = Array.from(widget.menuSpots).filter(item => item && item !== root);
        widget.menuSpots = wanted ? [...others, root] : others;
    }
    onWantedChanged: tell()
    Component.onCompleted: if (wanted) tell()
    Component.onDestruction: if (widget) widget.menuSpots = Array.from(widget.menuSpots).filter(item => item && item !== root)

    Connections {
        target: root.wanted ? root.control : null
        function onPressed() {
            root.held = false;
            if (!root.control.keyDown) long.restart();
        }
        function onReleased() { long.stop(); }
        function onInReachChanged() { if (!root.control.inReach) long.stop(); }
    }
    Timer {
        id: long
        interval: 420 // As the tiles of the sidebar
        onTriggered: {
            if (!root.control?.down) return;
            root.held = true;
            root.widget.menuAsked(root);
        }
    }
}
