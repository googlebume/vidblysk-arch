import QtQuick

/**
 * Base of everything that can be pressed: hover, press, drag out to cancel, Space and Enter, focus ring state, disabled.
 * Children go on top. Read `down`, `hovered`, `focusVisible`; connect to `clicked`.
 */
Item {
    id: root
    property string controlSize: "regular"
    readonly property var m: Theme.metrics(controlSize)
    property color tint: Theme.accent
    property bool focusable: true
    property bool focusOnPress: true // false: a click leaves the focus where it is, Tab still comes here
    property real reach: 0 // px around it that take a press too, for a small control
    property string label: "" // Accessible name
    property int role: Accessible.Button
    property int cursorShape: Qt.PointingHandCursor // Not as on macOS: what can be pressed says so. While disabled: SForbidden
    readonly property bool refuses: !enabled
    readonly property Item host: refuses ? Window.contentItem ?? null : null
    onHostChanged: if (host) SForbidden.watch(host)
    onRefusesChanged: if (!refuses) SForbidden.free(Window.contentItem ?? null)
    property alias acceptedButtons: mouse.acceptedButtons
    property alias pressPoint: mouse.at
    property alias preventStealing: mouse.preventStealing // A page may not take a drag away
    property int modifiers: 0 // Of the last press
    readonly property bool hovered: mouse.containsMouse && enabled
    readonly property bool down: enabled && ((mouse.pressed && mouse.pressedButtons & Qt.LeftButton && inReach) || keyDown)
    readonly property bool inReach: mouse.at.x > -slack && mouse.at.y > -slack && mouse.at.x < width + slack && mouse.at.y < height + slack
    readonly property real slack: Math.max(12, reach) // A small slip does not cancel
    property bool keyDown: false
    property bool byKeyboard: false
    readonly property bool focusVisible: activeFocus && byKeyboard
    // The visible body, a direct child with `radius` and `color`. A control that has one reacts like liquid: SLiquid.qml
    property Item plate: null
    property bool liquid: true
    property string intent: "" // destructive, change, create, info: the light of the press takes its color, see Theme.intentColor
    property color pressColor: Theme.intentColor(intent)
    readonly property bool tells: pressColor.a > 0
    readonly property real pressStrength: !tells ? 0 : Theme.dark ? Math.min(1, 0.27 / Math.max(0.05, Theme.luminance(pressColor))) : 1 // A white label on yellow
    function pressFill(usual: color): color { return tells ? Qt.alpha(pressColor, (Theme.liquid ? 0.24 : 0.42) * (0.4 + 0.6 * pressStrength)) : usual; } // For the pressed plate
    property Item hull: null // The surface it shares with other buttons, SGlass or SHull. The outline goes along with a pulled plate
    property real lift: 0 // How much it is pressed, 0…1, set by SLiquid
    readonly property bool flows: liquid && plate !== null
    onPlateChanged: if (plate) plate.z = -1 // The light of the press goes between it and the label
    signal clicked
    signal pressed
    signal released
    signal rightClicked(real x, real y)

    activeFocusOnTab: focusable && enabled
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    // Tab brings focus without a press. activeFocus, not focus: inside a FocusScope focus may stay true.
    // A window that comes back to the front keeps the ring as it was.
    property bool windowLeft: false
    onActiveFocusChanged: {
        if (activeFocus) {
            if (!windowLeft && !mouse.pressed) byKeyboard = true;
            windowLeft = false;
        } else {
            if (keyDown) SLiquid.release(root);
            keyDown = false;
            windowLeft = !(Window.active ?? true);
            if (!windowLeft) byKeyboard = false;
        }
    }

    Accessible.role: role
    Accessible.name: label
    Accessible.focusable: focusable
    Accessible.onPressAction: if (enabled) clicked()

    Keys.onPressed: event => {
        byKeyboard = true;
        if (event.key !== Qt.Key_Space && event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter) return;
        event.accepted = true;
        if (event.isAutoRepeat || keyDown) return;
        keyDown = true;
        if (flows) SLiquid.press(root, width / 2, height / 2);
        pressed();
    }
    Keys.onReleased: event => {
        if (!keyDown || event.isAutoRepeat || (event.key !== Qt.Key_Space && event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter)) return;
        event.accepted = true;
        keyDown = false;
        SLiquid.release(root);
        released();
        clicked();
    }
    function takeFocus(): void { // Of a press
        if (focusOnPress || !activeFocus) byKeyboard = false;
        if (!focusable || !focusOnPress) return;
        forceActiveFocus(Qt.MouseFocusReason);
        byKeyboard = false;
    }
    MouseArea {
        id: mouse
        property point at
        anchors.fill: parent
        anchors.margins: -root.reach
        hoverEnabled: true
        cursorShape: root.cursorShape
        acceptedButtons: Qt.LeftButton
        onPressed: event => {
            at = Qt.point(event.x - root.reach, event.y - root.reach);
            root.modifiers = event.modifiers;
            if (event.button === Qt.RightButton) return root.rightClicked(at.x, at.y);
            root.takeFocus();
            if (root.flows) SLiquid.press(root, at.x, at.y);
            root.pressed();
        }
        onPositionChanged: event => {
            at = Qt.point(event.x - root.reach, event.y - root.reach);
            if (pressed) SLiquid.move(root, at.x, at.y);
        }
        onReleased: event => {
            if (event.button !== Qt.LeftButton) return;
            SLiquid.release(root);
            root.released();
            if (root.inReach) root.clicked();
        }
        onCanceled: { SLiquid.release(root); root.released(); }
    }
}
