pragma ComponentBehavior: Bound
import qs.services
import qs.kit
import QtQuick

/** What a widget has in the edit mode: a minus, a corner to pull, and the keyboard. */
Item {
    id: root
    required property WidgetFrame frame
    readonly property var sizes: DesktopWidgets.types[frame.type]?.sizes ?? []
    readonly property bool busy: frame.busy
    property bool byKeyboard: false
    property string refusal: ""

    activeFocusOnTab: true
    onActiveFocusChanged: byKeyboard = activeFocus
    function click(): void {
        forceActiveFocus(Qt.MouseFocusReason);
        byKeyboard = false;
    }
    Accessible.role: Accessible.Button
    Accessible.focusable: true
    Accessible.name: `${frame.Accessible.name}, ${DesktopWidgets.sizeNames[DesktopWidgets.sizeOf(frame.entry)] ?? Translation.tr("Custom size")}`
    Accessible.description: [Translation.tr("Arrows move, plus and minus change the size, Delete removes, Enter opens the options"),
        frame.free ? Translation.tr("Shift with an arrow changes only the width or the height") : ""].filter(t => t).join(". ")
    Accessible.onPressAction: DesktopEdit.show(frame.modelData)

    function resize(by: int): void {
        if (frame.free) return stretch(by, by);
        const to = sizes[sizes.indexOf(frame.size) + by];
        if (to && !DesktopWidgets.resize(frame.modelData, to)) refuse();
    }
    function stretch(columns: int, rows: int): void { // By half a step of the grid
        const box = frame.box;
        const grid = DesktopWidgets.gridOf(frame.screen), to = DesktopWidgets.spanNear(frame.modelData, box.width + columns * grid.step / 2, box.height + rows * grid.step / 2, null);
        if (!to) return;
        if (!DesktopWidgets.stretch(frame.modelData, to.columns, to.rows) && to.crowded) refuse();
    }
    function refuse(): void {
        refusal = Translation.tr("No room");
        forget.restart();
    }
    function remove(): void {
        frame.parent.forceActiveFocus(); // Or the keys would go nowhere
        DesktopWidgets.remove(frame.modelData);
    }
    Timer { id: forget; interval: 1500; onTriggered: root.refusal = "" }
    Keys.onPressed: event => {
        const way = ({ [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] })[event.key];
        event.accepted = true;
        if (busy || event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) event.accepted = false;
        else if (way && frame.free && event.modifiers & Qt.ShiftModifier) stretch(way[0], way[1]);
        else if (way) DesktopWidgets.step(frame.modelData, way[0], way[1]);
        else if (event.key === Qt.Key_Plus || event.key === Qt.Key_Equal) resize(1);
        else if (event.key === Qt.Key_Minus) resize(-1);
        else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) remove();
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) DesktopEdit.show(frame.modelData);
        else event.accepted = false;
        if (event.accepted) byKeyboard = true;
    }

    SFocusRing { shown: root.activeFocus && root.byKeyboard && !root.busy; targetRadius: root.frame.radius }

    Rectangle { // Answer to a key or to the corner
        visible: root.refusal !== "" || (root.frame.stretch?.crowded ?? false)
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 12 }
        width: answer.implicitWidth + 20 // Over the edges of a tiny one
        height: answer.implicitHeight + 8
        radius: height / 2
        color: Theme.dangerFill
        SText { id: answer; anchors.centerIn: parent; text: root.refusal || Translation.tr("No room"); emphasized: true; color: "#ffffff" }
    }

    SControl {
        id: minus
        x: -9
        y: -9
        width: Math.max(26, Math.round(24 * Theme.textScale))
        height: width
        reach: 4
        focusable: false // Delete does it
        focusOnPress: false
        visible: !root.busy
        intent: "destructive"
        label: Translation.tr("Remove the widget")
        onClicked: root.remove()
        plate: disc
        SShadow { anchors.fill: disc; radius: disc.radius; blur: 10; offset.y: 2; color: Theme.shadow; z: -2 }
        Rectangle {
            id: disc
            anchors.fill: parent
            radius: height / 2
            color: minus.down ? Theme.mix(Theme.raisedBg, minus.pressColor, 0.35) : Theme.raisedBg
            border { width: 1; color: Theme.increaseContrast ? Theme.controlBorder : Theme.separator }
        }
        SIcon { anchors.centerIn: parent; name: "remove"; size: Math.round(parent.width * 0.7); weight: 700; color: Theme.label }
    }

    MouseArea { // The corner
        id: corner
        visible: root.sizes.length > 1 && !root.frame.dragging
        anchors { right: parent.right; bottom: parent.bottom; margins: -8 }
        width: 40
        height: 40
        hoverEnabled: true
        cursorShape: Qt.SizeFDiagCursor
        preventStealing: true
        property point grab // From the pointer to the corner of the widget
        onPressed: event => {
            const at = mapToItem(root.frame, event.x, event.y);
            root.click();
            grab = Qt.point(root.frame.width - at.x, root.frame.height - at.y);
        }
        onPositionChanged: event => {
            if (!pressed) return;
            const at = mapToItem(root.frame, event.x, event.y), width = at.x + grab.x, height = at.y + grab.y;
            if (root.frame.stretch || Math.hypot(width - root.frame.width, height - root.frame.height) >= Application.styleHints.startDragDistance / 2) root.frame.stretchTo(width, height);
        }
        onReleased: root.frame.endStretch(true)
        onCanceled: root.frame.endStretch(false)
        Accessible.role: Accessible.Grip
        Accessible.name: Translation.tr("Change the size")
        Canvas { // An arc along the round corner of the widget
            id: arc
            anchors.fill: parent
            readonly property real radius: Math.max(6, root.frame.radius - 5)
            readonly property bool strong: corner.containsMouse || corner.pressed
            readonly property var look: [radius, strong, Theme.label, Theme.raisedBg]
            onLookChanged: requestPaint()
            onPaint: {
                const c = getContext("2d"), end = width - 8 - 5, middle = end - radius;
                c.clearRect(0, 0, width, height);
                c.lineCap = "round";
                for (const [thick, color] of [[strong ? 8 : 7, Theme.raisedBg], [strong ? 5 : 4, Theme.label]]) {
                    c.beginPath();
                    c.arc(middle, middle, radius, 0.12, Math.PI / 2 - 0.12);
                    c.lineWidth = thick;
                    c.strokeStyle = color;
                    c.stroke();
                }
            }
        }
    }
}
