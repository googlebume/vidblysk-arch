import QtQuick
import "SDateMath.js" as M

/**
 * The clock of DatePicker().datePickerStyle(.graphical). Hands are dragged by any point, the hour hand follows the minutes past 12.
 * Keyboard: Up, Down a minute, Page Up, Page Down an hour.
 */
Item {
    id: root
    property date selection: new Date()
    property var minimumDate
    property var maximumDate
    property var locale: Qt.locale("uk_UA")
    property int minuteInterval: 1
    property color tint: Theme.accent
    property string label: Theme.tr("Час")
    property bool showsPeriod: true // AM or PM
    signal picked(date value)

    readonly property int minutes: M.minutesOf(selection)
    readonly property real middle: width / 2
    readonly property real zoom: Math.max(1, width / natural) // Made bigger, its numbers, marks and hands grow with it
    property string held: "" // hour, minute
    property bool byKeyboard: false

    function put(total: int): void {
        const v = M.clamp(M.withMinutes(selection, M.mod(total, 1440)), minimumDate, maximumDate);
        if (v.getTime() !== selection.getTime()) picked(v);
    }
    function near(glide: var, angle: real): real { return angle + Math.round((glide.value - angle) / 360) * 360; } // The short way round
    function settle(): void {
        if (held !== "minute") minuteGlide.go(near(minuteGlide, minutes % 60 * 6));
        if (held === "") hourGlide.go(near(hourGlide, minutes % 720 / 2));
    }
    onMinutesChanged: settle()
    Component.onCompleted: { minuteGlide.set(minutes % 60 * 6); hourGlide.set(minutes % 720 / 2); }
    SDateGlide { id: minuteGlide; response: 0.4; dampingFraction: 0.75; epsilon: 0.05 }
    SDateGlide { id: hourGlide; response: 0.4; dampingFraction: 0.75; epsilon: 0.05 }

    readonly property real natural: Math.round(156 * Math.max(1, Theme.textScale * 0.92))
    implicitWidth: natural
    implicitHeight: implicitWidth
    activeFocusOnTab: enabled
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    onActiveFocusChanged: byKeyboard = activeFocus && !mouse.pressed
    Accessible.role: Accessible.Dial
    Accessible.name: label
    Accessible.description: selection.toLocaleTimeString(locale, "HH:mm")
    Accessible.focusable: true
    Accessible.onIncreaseAction: put(minutes + minuteInterval)
    Accessible.onDecreaseAction: put(minutes - minuteInterval)
    Keys.onPressed: event => {
        const by = { [Qt.Key_Up]: minuteInterval, [Qt.Key_Right]: minuteInterval, [Qt.Key_Down]: -minuteInterval, [Qt.Key_Left]: -minuteInterval, [Qt.Key_PageUp]: 60, [Qt.Key_PageDown]: -60 }[event.key];
        if (!by) return;
        byKeyboard = true;
        event.accepted = true;
        put(minutes + by);
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Theme.controlBg
        border { width: 1; color: Theme.controlBorder }
        SFocusRing { shown: root.byKeyboard && root.activeFocus }
    }
    Repeater {
        model: 60
        Item {
            required property int index
            x: root.middle; y: root.middle
            rotation: index * 6
            Rectangle { x: -width / 2; y: 5 * root.zoom - root.middle; width: (index % 5 ? 1 : 2) * root.zoom; height: (index % 5 ? 3 : 5) * root.zoom; radius: width / 2; color: index % 5 ? Theme.label3 : Theme.label2 }
        }
    }
    Repeater {
        model: 12
        SText {
            required property int index
            readonly property real angle: (index + 1) * Math.PI / 6
            x: root.middle + Math.sin(angle) * (root.middle - 21 * root.zoom * Math.max(1, Theme.textScale * 0.9)) - width / 2
            y: root.middle - Math.cos(angle) * (root.middle - 21 * root.zoom * Math.max(1, Theme.textScale * 0.9)) - height / 2
            text: index + 1
            style: "callout"; emphasized: true
            font.pixelSize: Math.round(Theme.textSize("callout") * root.zoom)
        }
    }
    SText { // Tells 3 in the morning from 3 in the afternoon
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.middle * 1.32 - height / 2
        visible: root.showsPeriod
        text: root.minutes < 720 ? root.locale.amText : root.locale.pmText
        style: "subheadline"; level: "secondary"
        font.pixelSize: Math.round(Theme.textSize("subheadline") * root.zoom)
    }
    component Hand: Rectangle {
        property bool active
        x: root.middle - width / 2
        y: root.middle - height + width / 2
        radius: width / 2
        antialiasing: true
        color: active ? root.tint : Theme.label
        Behavior on color { SFade {} }
    }
    Hand { id: hourHand; width: 5 * root.zoom; height: root.middle * 0.5; active: root.held === "hour" || (root.held === "" && mouse.near === "hour"); transform: Rotation { origin.x: hourHand.width / 2; origin.y: hourHand.height - hourHand.width / 2; angle: hourGlide.value } }
    Hand { id: minuteHand; width: 3 * root.zoom; height: root.middle * 0.78; active: root.held === "minute" || (root.held === "" && mouse.near === "minute"); transform: Rotation { origin.x: minuteHand.width / 2; origin.y: minuteHand.height - minuteHand.width / 2; angle: minuteGlide.value } }
    Rectangle { anchors.centerIn: parent; width: 9 * root.zoom; height: width; radius: width / 2; color: Theme.label; Rectangle { anchors.centerIn: parent; width: 3 * root.zoom; height: width; radius: width / 2; color: Theme.controlBg } }

    MouseArea {
        id: mouse
        property string near: "" // The hand that a press would take
        property real lastAngle
        property real raw // Minutes, not rounded
        property int startMinutes
        property var before
        function angleAt(x: real, y: real): real { return Math.atan2(x - root.middle, root.middle - y) * 180 / Math.PI; }
        function gap(a: real, b: real): real { return Math.abs(M.mod(a - b + 180, 360) - 180); }
        function handAt(x: real, y: real): string {
            const far = Math.hypot(x - root.middle, y - root.middle), a = angleAt(x, y);
            if (far > root.middle || far < 6) return "";
            const h = gap(a, hourGlide.value), m = gap(a, minuteGlide.value);
            return far > hourHand.height + 6 || m < h ? "minute" : "hour";
        }
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: root.held !== "" ? Qt.ClosedHandCursor : near !== "" ? Qt.OpenHandCursor : Qt.ArrowCursor
        onExited: near = ""
        onPressed: event => {
            root.forceActiveFocus(Qt.MouseFocusReason);
            root.byKeyboard = false;
            const hand = handAt(event.x, event.y);
            if (hand === "") return;
            before = root.selection;
            lastAngle = angleAt(event.x, event.y);
            raw = startMinutes = root.minutes;
            root.held = hand;
            (hand === "hour" ? hourGlide : minuteGlide).grab();
            // A press away from the hand brings it there, a press on it keeps the offset
            const jump = M.mod(lastAngle - (hand === "hour" ? hourGlide : minuteGlide).value + 180, 360) - 180;
            if (Math.abs(jump) > 14) turn(jump);
        }
        function turn(by: real): void {
            raw += root.held === "minute" ? by / 6 : by * 2;
            const g = root.minuteInterval;
            root.put(root.held === "minute" ? Math.round(raw / g) * g : startMinutes + Math.round((raw - startMinutes) / 60) * 60);
            if (root.held === "minute") { minuteGlide.value = raw * 6; hourGlide.set(raw / 2); }
            else hourGlide.value = raw / 2;
        }
        onPositionChanged: event => {
            if (root.held === "") { near = handAt(event.x, event.y); return; }
            const a = angleAt(event.x, event.y);
            turn(M.mod(a - lastAngle + 180, 360) - 180);
            lastAngle = a;
        }
        onReleased: event => { root.held = ""; near = handAt(event.x, event.y); root.settle(); }
        onCanceled: { const back = before; root.held = ""; if (back) root.picked(back); root.settle(); }
    }
    SForbiddenArea {}
}
