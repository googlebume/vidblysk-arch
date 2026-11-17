import QtQuick

/**
 * Toggle. toggleStyle: automatic (a checkbox, as on macOS), checkbox, switch, button.
 * `design: "glass"` with a `backdrop`: a switch of liquid glass, its knob is a drop tied to the pool of color.
 * While pressed, one that is off shows the color it is about to get. `intent` is what the press does now, so give it by state:
 * `intent: isOn ? "destructive" : ""` is red under the press that turns protection off.
 * `isOn` changes by itself; `toggled(isOn)` tells about the action of the user. `mixed`: sources disagree, a click turns all on.
 */
SControl {
    id: root
    property bool isOn: false
    property bool mixed: false
    property string text
    property string icon
    property string toggleStyle: "automatic"
    property bool labelsHidden: false // .labelsHidden(): the name stays for VoiceOver
    property string design: "plain" // or "glass", for a switch over a picture
    property Item backdrop: null // What the glass bends. Must not contain the toggle
    signal toggled(bool isOn)

    readonly property bool isSwitch: toggleStyle === "switch"
    readonly property bool isButton: toggleStyle === "button"
    readonly property bool pressing: down || grip.pressed
    // It was off when it was pressed. Kept while the light of the press goes out, or that would change its color half way
    property bool coming: true
    Binding { root.coming: !root.isOn; when: !root.pressing && !(button?.down ?? false) && root.lift <= 0 && (button?.lift ?? 0) <= 0; restoreMode: Binding.RestoreNone }
    pressColor: intent !== "" ? Theme.intentColor(intent) : Theme.actionColors && coming && !isSwitch && Theme.windowActive ? tint : "transparent"
    readonly property bool roomy: isSwitch && design === "glass" // A drop needs room to leave its pool
    readonly property bool flowing: isSwitch && Theme.liquidGlass // The color is a liquid: a pool, a neck, a drop under the thumb
    readonly property bool glassy: roomy && backdrop !== null && flowing
    readonly property bool overPicture: roomy && backdrop !== null && !glassy // Contrast or no transparency: the picture must not show through
    readonly property color groove: overPicture ? Theme.overPicture(Theme.track) : Theme.track
    readonly property SButton button: buttonLoader.item as SButton
    readonly property alias thumb: lens
    readonly property alias liquidTrack: liquidTrack.item // On a plain track only while something moves
    property bool wet: false
    function pour(): void { if (flowing && visible) wet = true; }
    function dry(): void { if (!pressing && !motion.running && !lens.lifted && !liquidTrack.item?.active) wet = false; }
    readonly property bool checked: isOn // Read by Accessible
    readonly property real box: Math.round((({ mini: 12, small: 14, regular: 16, large: 19, extraLarge: 23 })[controlSize] ?? 16) * Math.max(1, Theme.textScale * 0.9)) // Grows with the text
    readonly property real switchHeight: Math.round(((roomy ? { mini: 18, small: 22, regular: 28, large: 34, extraLarge: 44 } : { mini: 16, small: 19, regular: 22, large: 26, extraLarge: 32 })[controlSize] ?? 22) * Math.max(1, Theme.textScale * 0.9))
    readonly property bool named: !labelsHidden && (text !== "" || icon !== "")

    function flip(): void { set(mixed ? true : !isOn); }
    function set(on: bool): void {
        if (on === isOn && !mixed) return;
        if (mixed) Theme.write(root, "mixed", false);
        Theme.write(root, "isOn", on); // The binding of the page stays
        toggled(on);
    }
    label: text || icon
    role: Accessible.CheckBox
    Accessible.checkable: true
    Accessible.checked: isOn
    Accessible.checkStateMixed: mixed
    Accessible.onToggleAction: flip()
    focusable: !isButton // The button inside takes the focus
    implicitHeight: isButton ? button?.implicitHeight ?? 0 : Math.max(isSwitch ? switchHeight : box, named ? title.height : 0)
    implicitWidth: isButton ? button?.implicitWidth ?? 0 : (isSwitch ? track.width : box) + (named ? title.natural + title.gap : 0)
    onClicked: { if (isSwitch) motion.fly(); flip(); }
    plate: isSwitch || isButton ? null : check // The button inside has its own

    // Checkbox: the label comes after
    Rectangle {
        id: check
        readonly property bool filled: root.isOn || root.mixed
        visible: !root.isSwitch && !root.isButton
        width: root.box
        height: root.box
        y: caption.lineCount > 1 ? (title.height / caption.lineCount - height) / 2 : (parent.height - height) / 2 // Next to the first line
        radius: root.box * 0.3
        color: {
            if (!filled) return root.pressing ? root.pressFill(Theme.fillPressed) : root.hovered ? Theme.fillHover : Theme.fill;
            const on = Theme.windowActive ? root.tint : Theme.selection;
            return Theme.mix(on, Theme.dark ? "#ffffff" : "#000000", root.pressing ? 0.2 : root.hovered ? 0.08 : 0);
        }
        border.width: filled ? 0 : 1
        border.color: Theme.controlBorder
        Behavior on color { enabled: !root.pressing; SFade {} }
        SFocusRing { shown: root.focusVisible && check.visible }
        SIcon {
            id: mark
            property bool dash: false // Keeps its shape while it fades away
            property real shown: check.filled ? 1 : 0
            anchors.centerIn: parent
            name: dash ? "remove" : "check"
            size: root.box * 0.95
            weight: 700
            color: Theme.windowActive ? Theme.onColor(root.tint) : Theme.selectionInk
            opacity: Math.min(1, shown)
            scale: Theme.reduceMotion ? 1 : 0.5 + 0.5 * shown
            Behavior on shown { SSpring { response: 0.28; dampingFraction: 0.7; epsilon: 0.001 } }
            readonly property int state3: root.mixed ? 2 : root.isOn ? 1 : 0
            onState3Changed: if (state3) dash = state3 === 2
            Component.onCompleted: dash = root.mixed
        }
    }

    // Switch: the label comes first
    Rectangle {
        id: track
        readonly property real margin: height / 14
        readonly property real travel: width - lens.width - margin * 2
        visible: root.isSwitch
        x: parent.width - width
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(height * (root.roomy ? 2.5 : 64 / 28))
        height: root.switchHeight
        radius: height / 2
        readonly property bool hint: root.pressing && root.enabled && !root.isOn && !root.mixed // Its color wells up under the knob
        property color paint: root.pressing && root.tells ? root.pressColor : Theme.windowActive ? root.tint : Theme.selection
        Behavior on paint { SFade {} }
        // Under the finger the color goes with the knob
        readonly property color shade: Theme.mix(root.groove, paint, grip.dragged ? grip.knob : root.mixed ? 0.5 : root.isOn ? 1 : hint ? 0.25 : 0)
        color: liquidTrack.item ? "transparent" : shade
        border.width: Theme.increaseContrast ? 1 : 0
        border.color: Theme.controlBorder
        Behavior on color { enabled: !grip.dragged && !root.flowing; SFade {} }
        SFocusRing { shown: root.focusVisible && root.isSwitch }
        SKnobMotion { // Under the finger exactly there. SLiquidKnob alone comes some px later
            id: motion
            length: lens.width
            travel: track.travel
            visible: root.visible && root.isSwitch
            target: track.margin + grip.knob * track.travel
            grabbed: grip.dragged
            held: root.pressing // Its lens swells together with the real one
            onRunningChanged: if (running) root.pour(); else Qt.callLater(root.dry) // It begins to run before the knob leaves its old place
        }
        SLiquidKnob {
            id: lens
            visible: root.isSwitch
            y: track.margin
            z: 1
            width: height * aspect
            height: track.height - track.margin * 2
            targetX: motion.position
            held: root.isSwitch && root.enabled && (root.pressing || motion.flying)
            pull: rubber(grip.beyond)
            trackLength: track.width
            trackHeight: track.height
            pool: liquidTrack.item
            fillColor: liquidTrack.item ? Qt.alpha(track.paint, root.glassy ? 0.82 : 1) : track.shade
            trackColor: root.glassy ? (liquidTrack.item?.glassColor ?? Theme.track) : liquidTrack.item ? Theme.track : track.shade
            onLiftedChanged: if (!lifted) Qt.callLater(root.dry)
            Rectangle { // A white knob on a light track needs an edge
                anchors.fill: parent
                visible: Theme.increaseContrast
                radius: height / 2
                color: "transparent"
                border.width: 1
                border.color: Theme.controlBorder
            }
        }
        Loader {
            id: liquidTrack
            active: root.flowing && (root.glassy || root.wet)
            anchors.fill: parent
            sourceComponent: SLiquidTrack {
                kind: "switch"
                backdrop: root.glassy ? root.backdrop : null
                inset: root.glassy ? 1.5 : 0
                first: track.margin + lens.width / 2
                last: first + track.travel
                target: motion.position + lens.width / 2
                leadX: lens.height * 0.36
                leadY: leadX
                hint: track.hint
                covered: lens.lifted
                paints: [track.paint]
                onActiveChanged: if (!active) Qt.callLater(root.dry)
            }
        }
        // A drag is decided by where the knob is let go. Going back to the start changes nothing
        MouseArea {
            id: grip
            property real startX
            property real startY
            property real start
            property bool dragged: false
            property real beyond: 0 // px past the end
            property real knob: root.mixed ? 0.5 : root.isOn ? 1 : 0
            function rest(): void {
                dragged = false; // First: the knob keeps its place and speed
                beyond = 0;
                knob = Qt.binding(() => root.mixed ? 0.5 : root.isOn ? 1 : 0);
            }
            anchors.fill: parent
            anchors.margins: -4
            enabled: root.isSwitch
            cursorShape: root.cursorShape
            onPressed: event => {
                startX = event.x;
                startY = event.y;
                start = knob;
                preventStealing = false;
                root.takeFocus();
            }
            onPositionChanged: event => {
                const dx = event.x - startX, dy = event.y - startY;
                if (!dragged) {
                    if (Math.hypot(dx, dy) < 4) return;
                    dragged = true;
                    preventStealing = Math.abs(dx) > Math.abs(dy); // Otherwise the page may scroll, which cancels
                }
                const wanted = start + dx / track.travel;
                knob = Math.max(0, Math.min(1, wanted));
                beyond = (wanted - knob) * track.travel;
            }
            onReleased: {
                const moved = dragged, on = knob > 0.5, before = start;
                rest();
                if (!moved) { motion.fly(); root.flip(); }
                else if (on !== (before > 0.5) || root.mixed) root.set(on);
            }
            onCanceled: rest()
        }
    }

    Loader {
        id: buttonLoader
        active: root.isButton
        anchors.fill: parent
        sourceComponent: SButton {
            text: root.labelsHidden && root.icon ? "" : root.text
            icon: root.icon
            label: root.label
            controlSize: root.controlSize
            tint: root.tint
            intent: root.intent
            focusOnPress: root.focusOnPress
            pressColor: root.isOn && !root.coming ? "transparent" : root.pressColor
            toggled: root.isOn
            role: Accessible.CheckBox
            Accessible.checkable: true
            Accessible.checked: root.isOn
            onTriggered: root.flip()
        }
    }
    Row {
        id: title
        readonly property real gap: root.isSwitch ? 10 : root.m.gap + 1
        readonly property real symbol: root.icon !== "" ? root.m.icon + spacing : 0
        readonly property real natural: Math.ceil(caption.implicitWidth) + symbol
        visible: root.named && !root.isButton
        x: root.isSwitch ? 0 : root.box + gap
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.m.gap
        SIcon { visible: root.icon !== ""; name: root.icon; size: root.m.icon; anchors.verticalCenter: parent.verticalCenter }
        SText { // Wraps when the toggle is narrower than its label
            id: caption
            text: root.text
            font.pixelSize: root.m.font
            width: Math.min(Math.ceil(implicitWidth), Math.max(20, root.width - (root.isSwitch ? track.width : root.box) - title.gap - title.symbol))
            wrapMode: Text.WordWrap
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
