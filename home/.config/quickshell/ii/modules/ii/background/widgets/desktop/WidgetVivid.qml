import QtQuick

/** Marks a place in a WidgetContent where WidgetInk leaves the colors as they are: a white knob, the glass over the wallpaper. Lies over that part and draws nothing. */
Item {
    id: root
    required property Item widget // The WidgetContent
    property bool wanted: true
    property real radius: Math.min(width, height) / 2
    property real band: 0 // Only a ring of this width, 0: all of it
    function tell(): void { // By a list of its own each time, or the binding would not see it
        if (!widget) return;
        const others = Array.from(widget.vivid).filter(item => item && item !== root);
        widget.vivid = wanted ? [...others, root] : others;
    }
    onWantedChanged: tell()
    Component.onCompleted: if (wanted) tell()
    Component.onDestruction: if (widget) widget.vivid = Array.from(widget.vivid).filter(item => item && item !== root)
}
