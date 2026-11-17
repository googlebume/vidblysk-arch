import QtQuick

/**
 * Stepper(value:in:step:format:). Two halves; holding repeats faster and faster, Shift makes ten steps at once.
 * `design: "glass"` with a `backdrop`: two drops, the pressed one swells into the other.
 * `hasField` adds an editable number, as macOS apps do.
 */
Item {
    id: root
    property real value: 0
    property real from: -Infinity
    property real to: Infinity
    property real step: 1
    property bool wraps: false
    property string text
    property bool labelsHidden: false
    property string controlSize: "regular"
    property string design: "plain" // or "glass", for a stepper over a picture
    property Item backdrop: null // What the glass bends. Must not contain the stepper
    readonly property bool roomy: design === "glass"
    readonly property bool flowing: Theme.liquidGlass // A pressed half swells into the other and pulls the outline with it
    readonly property bool glassy: roomy && backdrop !== null && flowing
    readonly property bool overPicture: roomy && backdrop !== null && !glassy // Contrast or no transparency: the picture must not show through
    readonly property alias liquidTrack: liquidTrack.item
    property bool hasField: false
    property bool showsValue: !hasField
    property var format: v => Number(v.toPrecision(12)).toLocaleString(Qt.locale(), "f", decimals)
    property var parse: s => { try { return Number.fromLocaleString(Qt.locale(), s.trim()); } catch (e) { return NaN; } }
    readonly property int decimals: (String(step).split(".")[1] ?? "").length
    readonly property var m: Theme.metrics(controlSize)
    readonly property alias invalid: field.invalid
    readonly property alias field: field
    readonly property alias buttons: pad
    signal edited(real value)

    function can(direction: int): bool { return wraps || (direction > 0 ? value < to : value > from); }
    function set(v: real): void {
        const next = Number(v.toPrecision(12));
        if (next === value) return;
        Theme.write(root, "value", next); // The binding of the page stays
        edited(next);
    }
    function move(direction: int, times: int): void {
        const next = value + direction * step * times;
        if (wraps && next > to) set(from);
        else if (wraps && next < from) set(to);
        else set(Math.max(from, Math.min(to, next)));
    }
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Row {
        id: row
        spacing: 8
        SText { visible: text !== "" && !root.labelsHidden; text: root.text; font.pixelSize: root.m.font; anchors.verticalCenter: parent.verticalCenter }
        SText { visible: root.showsValue; text: root.format(root.value); font.pixelSize: root.m.font; font.features: ({ tnum: 1 }); level: "secondary"; anchors.verticalCenter: parent.verticalCenter }
        Rectangle {
            id: field
            property bool invalid: false
            property alias input: input
            visible: root.hasField
            width: Math.max(56, input.contentWidth + 18)
            height: root.m.height - 4
            anchors.verticalCenter: parent.verticalCenter
            radius: Math.min(root.m.radius, height / 2) - 1
            color: Theme.controlBg
            border.width: 1
            border.color: invalid ? Theme.destructive : Theme.controlBorder
            SFocusRing { shown: input.activeFocus; border.color: field.invalid ? Qt.alpha(Theme.destructive, 0.6) : Theme.focusRing }
            TextInput {
                id: input
                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                verticalAlignment: TextInput.AlignVCenter
                horizontalAlignment: TextInput.AlignRight
                clip: true
                activeFocusOnTab: true
                selectByMouse: true
                color: Theme.label
                selectionColor: Theme.textSelection
                selectedTextColor: Theme.label
                font { family: Theme.fontFamily; pixelSize: root.m.font; features: ({ tnum: 1 }) }
                renderType: TextInput.NativeRendering
                Accessible.role: Accessible.SpinBox
                Accessible.name: root.text
                function show(): void { text = root.format(root.value); field.invalid = false; }
                function commit(): void { // A number out of range goes to the nearest limit, nonsense goes back
                    const v = root.parse(text);
                    if (!isNaN(v)) root.set(Math.max(root.from, Math.min(root.to, v)));
                    show();
                }
                onTextEdited: { const v = root.parse(text); field.invalid = isNaN(v) || v < root.from || v > root.to; }
                onAccepted: { commit(); selectAll(); }
                onActiveFocusChanged: if (activeFocus) selectAll(); else { commit(); deselect(); }
                Keys.onUpPressed: { commit(); root.move(1, 1); }
                Keys.onDownPressed: { commit(); root.move(-1, 1); }
                Keys.onEscapePressed: { show(); selectAll(); }
                Component.onCompleted: show()
                Connections { target: root; function onValueChanged() { input.show(); } }
            }
        }
        SControl {
            id: pad
            property bool repeated: false
            property int count: 0
            property int keyHalf: 0
            // 1: upper, -1: lower, 0: the pointer went away
            readonly property int half: keyHalf ? keyHalf : !down || keyDown ? 0 : pressPoint.y < height / 2 ? 1 : -1
            readonly property int hoverHalf: !hovered ? 0 : over.point.position.y < height / 2 ? 1 : -1
            readonly property real value: root.value // Read by Accessible
            readonly property real minimumValue: root.from
            readonly property real maximumValue: root.to
            readonly property real stepSize: root.step
            plate: root.flowing ? null : plate
            controlSize: root.controlSize
            label: root.text
            role: Accessible.SpinBox
            Accessible.onIncreaseAction: root.move(1, 1)
            Accessible.onDecreaseAction: root.move(-1, 1)
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: Math.round(root.m.height * (root.roomy ? 1.05 : 0.72))
            implicitHeight: Math.round(root.m.height * (root.roomy ? 1.55 : 1) / 2) * 2
            property point origin
            function pull(distance: real): real { return keyDown || keyHalf ? 0 : SLiquid.rubber(distance, 9); }
            onPressed: { origin = pressPoint; repeated = false; count = 0; }
            // On release, so that dragging out cancels, unless it has been repeating
            onClicked: if (!repeated && !byKeyboard) root.move(pressPoint.y < height / 2 ? 1 : -1, modifiers & Qt.ShiftModifier ? 10 : 1)
            Keys.onUpPressed: { byKeyboard = true; keyHalf = 1; flash.restart(); root.move(1, 1); }
            Keys.onDownPressed: { byKeyboard = true; keyHalf = -1; flash.restart(); root.move(-1, 1); }
            Timer { id: flash; interval: Theme.duration(120); onTriggered: pad.keyHalf = 0 }
            Timer {
                interval: !pad.repeated ? 400 : Math.max(25, 110 - pad.count * 5)
                repeat: true
                running: pad.half !== 0 && !pad.keyHalf && root.can(pad.half)
                onTriggered: { pad.repeated = true; pad.count++; root.move(pad.half, pad.modifiers & Qt.ShiftModifier ? 10 : 1); }
            }
            HoverHandler { id: over }
            Rectangle {
                id: plate
                anchors.fill: parent
                radius: Math.min(width / 2, root.m.radius)
                color: root.flowing ? "transparent" : root.overPicture ? Theme.overPicture(Theme.fill) : Theme.fill
                border.width: Theme.increaseContrast ? 1 : 0
                border.color: Theme.controlBorder
                SFocusRing { shown: pad.focusVisible }
                Loader {
                    id: liquidTrack
                    active: root.flowing
                    anchors.fill: parent
                    sourceComponent: SLiquidTrack {
                        kind: "stepper"
                        backdrop: root.glassy ? root.backdrop : null
                        ground: Theme.fill
                        readonly property color ink: Qt.alpha(Theme.fillPressed, 0)
                        function shadeOf(half: int): color { return pressed === half ? Theme.fillPressed : pad.hoverHalf === half && root.can(half) ? Theme.fill : ink; }
                        property color upper: shadeOf(1)
                        property color lower: shadeOf(-1)
                        Behavior on upper { SFade {} }
                        Behavior on lower { SFade {} }
                        upright: true
                        inset: 2.5
                        corner: plate.radius
                        leadCorner: plate.radius - inset
                        along: pad.half ? -pad.pull(pad.pressPoint.y - pad.origin.y) : 0
                        across: pad.half ? pad.pull(pad.pressPoint.x - pad.origin.x) : 0
                        pressed: pad.half && root.can(pad.half) ? pad.half : 0
                        paints: root.glassy ? [Qt.rgba(1, 1, 1, Theme.dark ? 0.26 : 0.55)] : [upper, lower]
                        light: pad.pressPoint
                        glow: pad.half && !pad.keyHalf ? 1 : 0
                        Behavior on glow { NumberAnimation { duration: Theme.duration(160) } }
                    }
                }
                Repeater {
                    model: [1, -1]
                    Rectangle {
                        id: part
                        required property int modelData
                        readonly property bool usable: root.can(modelData)
                        readonly property bool active: pad.half === modelData && usable
                        width: plate.width
                        height: plate.height / 2
                        y: modelData > 0 ? 0 : height
                        topLeftRadius: modelData > 0 ? plate.radius : 0
                        topRightRadius: topLeftRadius
                        bottomLeftRadius: modelData < 0 ? plate.radius : 0
                        bottomRightRadius: bottomLeftRadius
                        color: root.flowing ? "transparent" : active ? Theme.fillPressed : pad.hoverHalf === modelData && usable ? Theme.fill : "transparent"
                        Behavior on color { enabled: !part.active; SFade {} }
                        SIcon {
                            anchors.centerIn: parent
                            name: part.modelData > 0 ? "keyboard_arrow_up" : "keyboard_arrow_down"
                            size: Math.min(part.height + 4, root.m.icon)
                            weight: 600
                            opacity: part.usable ? 1 : 0.3
                        }
                    }
                }
                Rectangle { visible: !root.glassy; width: parent.width - 8; x: 4; height: 1; y: parent.height / 2; color: Theme.separator }
            }
        }
    }
}
