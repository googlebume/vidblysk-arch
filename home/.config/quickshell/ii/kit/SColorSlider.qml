import QtQuick

/** One channel of a color: the track shows what each place gives. A name, the track, a number. */
Item {
    id: root
    property string label
    property real value: 0 // 0…1
    property real units: 255 // What the number shows at the end: 255, 360, 100
    property string suffix
    property var colorAt: t => Qt.rgba(t, t, t, 1)
    property bool transparent: false // Opacity: a checkerboard under the track
    property alias track: track
    property alias number: number
    readonly property int shown: Math.round(value * units)
    signal moved(real value)

    function set(v: real): void { const c = Math.max(0, Math.min(1, v)); if (c !== value) moved(c); }
    implicitWidth: 240
    implicitHeight: Math.max(26, number.implicitHeight)
    readonly property real nameWidth: Math.round(16 * Theme.textScale)

    SText { width: root.nameWidth; anchors.verticalCenter: parent.verticalCenter; text: root.label.charAt(0); level: "secondary"; style: "callout"; visible: root.label !== "" }
    Item {
        id: track
        readonly property real knob: 20
        readonly property real room: width - knob
        // Read by the accessibility bridge
        readonly property real value: root.shown
        readonly property real minimumValue: 0
        readonly property real maximumValue: root.units
        readonly property real stepSize: 1
        property bool byKeyboard: false
        x: root.nameWidth + 4
        width: root.width - x - number.width - 8
        height: parent.height
        activeFocusOnTab: root.enabled
        onActiveFocusChanged: byKeyboard = activeFocus && !mouse.pressed
        Accessible.role: Accessible.Slider
        Accessible.name: root.label
        Accessible.focusable: true
        Accessible.onIncreaseAction: root.set((root.shown + 1) / root.units)
        Accessible.onDecreaseAction: root.set((root.shown - 1) / root.units)
        Keys.onPressed: event => {
            const far = event.modifiers & Qt.ShiftModifier ? 10 : 1;
            const by = { [Qt.Key_Left]: -far, [Qt.Key_Down]: -far, [Qt.Key_Right]: far, [Qt.Key_Up]: far, [Qt.Key_PageDown]: -10, [Qt.Key_PageUp]: 10 }[event.key];
            if (by) root.set((root.shown + by) / root.units);
            else if (event.key === Qt.Key_Home) root.set(0);
            else if (event.key === Qt.Key_End) root.set(1);
            else return;
            byKeyboard = true;
            event.accepted = true;
        }
        Rectangle {
            id: groove
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 14
            radius: 7
            color: "transparent"
            SColorChecker { anchors.fill: parent; radius: 7; visible: root.transparent }
            Rectangle {
                anchors.fill: parent
                radius: 7
                border { width: 1; color: Theme.controlBorder }
                gradient: Gradient { // Seven stops: enough for the hue circle, exact for the straight ones
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: root.colorAt(0) }
                    GradientStop { position: 1 / 6; color: root.colorAt(1 / 6) }
                    GradientStop { position: 2 / 6; color: root.colorAt(2 / 6) }
                    GradientStop { position: 3 / 6; color: root.colorAt(3 / 6) }
                    GradientStop { position: 4 / 6; color: root.colorAt(4 / 6) }
                    GradientStop { position: 5 / 6; color: root.colorAt(5 / 6) }
                    GradientStop { position: 1; color: root.colorAt(1) }
                }
            }
        }
        Rectangle {
            x: root.value * track.room
            anchors.verticalCenter: parent.verticalCenter
            width: track.knob; height: track.knob; radius: width / 2
            color: Theme.knob
            border { width: 1; color: Theme.shadow }
            Behavior on x { enabled: !Theme.reduceMotion; SSpring { response: 0.18; dampingFraction: 0.75 } } // A press on the track brings the knob, it does not jump
            scale: mouse.pressed && !Theme.reduceMotion ? 1.12 : 1
            Behavior on scale { SSpring { response: 0.25; dampingFraction: 0.6; epsilon: 0.001 } }
            SColorChecker { anchors.fill: parent; anchors.margins: 3; radius: 7; visible: root.transparent }
            Rectangle { anchors.fill: parent; anchors.margins: 3; radius: width / 2; color: root.colorAt(root.value) }
            SFocusRing { shown: track.byKeyboard && track.activeFocus; gap: -1 }
        }
        MouseArea {
            id: mouse
            cursorShape: Qt.PointingHandCursor
            property real grab
            anchors.fill: parent
            preventStealing: true
            onPressed: event => {
                track.forceActiveFocus(Qt.MouseFocusReason);
                track.byKeyboard = false;
                const at = root.value * track.room;
                grab = event.x >= at && event.x <= at + track.knob ? event.x - at : track.knob / 2; // A press on the track brings the knob
                root.set((event.x - grab) / track.room);
            }
            onPositionChanged: event => root.set((event.x - grab) / track.room)
        }
    }
    SAccessField {
        id: number
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: Math.round(46 * Math.max(1, Theme.textScale))
        controlSize: "small"
        alignment: Text.AlignHCenter
        label: root.label + Theme.tr(", число")
        invalid: input.activeFocus && !(/^\d+$/.test(text) && Number(text) <= root.units)
        onEdited: t => { if (/^\d+$/.test(t) && Number(t) <= root.units) root.set(Number(t) / root.units); }
        onStepped: by => root.set((root.shown + by) / root.units)
        onSubmitted: sync()
        function sync(): void { text = root.shown + root.suffix; }
        Component.onCompleted: sync()
        Connections { target: root; function onShownChanged() { if (!number.input.activeFocus || Number(number.text) !== root.shown) number.sync(); } }
        Connections { target: number.input; function onActiveFocusChanged() { number.input.activeFocus ? number.text = root.shown : number.sync(); } }
    }
    SForbiddenArea {}
}
