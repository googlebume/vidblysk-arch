import QtQuick
import QtQuick.Shapes
import "SColorMath.js" as C

/** The panel of ColorPicker: a grid, a spectrum, sliders; opacity, hex, saved colors. Reports with `picked`. */
Column {
    id: root
    property color selection: Theme.blue
    property bool supportsOpacity: true
    property var savedColors: []
    property int mode: 0 // 0 grid, 1 spectrum, 2 sliders
    property int scale3: 0 // 0 RGB, 1 HSB, 2 gray
    signal picked(color value)
    signal savedColorsEdited(var colors)
    signal eyedropperRequested

    // Hue and saturation live here: black and gray would lose them
    property real hue: 0
    property real saturation: 0
    property real brightness: 1
    property real alpha: 1
    readonly property color opaque: Qt.rgba(selection.r, selection.g, selection.b, 1)
    readonly property real wide: Math.round(264 * Math.max(1, Theme.textScale * 0.9))
    readonly property real tall: Math.round(wide / 12) * 10
    readonly property string hex: hexOf(selection)
    function hexOf(c: color): string { return C.hex(c); }
    function near(a: color, b: color): bool { return hexOf(a) === hexOf(b); }
    function parse(t: string): var {
        const c = C.parse(t);
        return c ? Qt.rgba(c[0], c[1], c[2], supportsOpacity ? c[3] ?? alpha : 1) : null;
    }
    function read(): void { // The color came from outside
        if (near(selection, Qt.hsva(hue, saturation, brightness, alpha))) return;
        if (selection.hsvHue >= 0) hue = selection.hsvHue;
        if (selection.hsvValue > 0) saturation = selection.hsvSaturation;
        brightness = selection.hsvValue;
        alpha = selection.a;
    }
    function hsb(h: real, s: real, b: real): void { hue = h; saturation = s; brightness = b; picked(Qt.hsva(h, s, b, alpha)); }
    function rgb(r: real, g: real, b: real): void { picked(Qt.rgba(r, g, b, alpha)); }
    function save(): void { if (!savedColors.some(c => near(c, selection))) savedColorsEdited(savedColors.concat([selection])); }
    function start(): void { tabs.forceActiveFocus(Qt.TabFocusReason); } // Keyboard goes in from the top
    onSelectionChanged: read()
    Component.onCompleted: read()
    spacing: 12

    SColorTabs {
        id: tabs
        width: root.wide
        focus: true
        label: Theme.tr("Спосіб вибору")
        options: [Theme.tr("Сітка"), Theme.tr("Спектр"), Theme.tr("Повзунки")]
        currentIndex: root.mode
        onPicked: i => root.mode = i
    }
    Item { // The same size for the three ways, so the popup does not jump
        width: root.wide
        height: root.tall
        Item {
            id: swatches
            readonly property real cell: root.wide / 12
            readonly property real cellTall: root.tall / 10
            property int at: 0
            property bool byKeyboard: false
            function colorOf(i: int): color {
                const col = i % 12, row = Math.floor(i / 12);
                if (row === 0) { const v = 1 - col / 11; return Qt.rgba(v, v, v, 1); }
                const h = ((col * 30 + 195) % 360) / 360;
                return row <= 4 ? Qt.hsva(h, 1, 0.3 + row * 0.15, 1) : row === 5 ? Qt.hsva(h, 1, 1, 1) : Qt.hsva(h, 1 - (row - 5) * 0.18, 1, 1);
            }
            function choose(i: int): void { at = Math.max(0, Math.min(119, i)); const c = colorOf(at); root.rgb(c.r, c.g, c.b); }
            visible: root.mode === 0
            anchors.fill: parent
            activeFocusOnTab: true
            onActiveFocusChanged: byKeyboard = activeFocus && !gridMouse.pressed
            Accessible.role: Accessible.ColorChooser
            Accessible.name: Theme.tr("Сітка кольорів")
            Accessible.description: root.hex
            Accessible.focusable: true
            Keys.onPressed: event => {
                const col = at % 12;
                const to = { [Qt.Key_Left]: col ? at - 1 : at, [Qt.Key_Right]: col < 11 ? at + 1 : at, [Qt.Key_Up]: at >= 12 ? at - 12 : at, [Qt.Key_Down]: at < 108 ? at + 12 : at,
                    [Qt.Key_Home]: at - col, [Qt.Key_End]: at - col + 11, [Qt.Key_Space]: at }[event.key];
                if (to === undefined) return;
                event.accepted = true;
                byKeyboard = true;
                choose(to);
            }
            Repeater {
                model: 120
                Rectangle {
                    required property int index
                    readonly property int col: index % 12
                    readonly property int row: Math.floor(index / 12)
                    x: Math.round(col * swatches.cell); y: Math.round(row * swatches.cellTall)
                    width: Math.round((col + 1) * swatches.cell) - x; height: Math.round((row + 1) * swatches.cellTall) - y
                    topLeftRadius: index === 0 ? 8 : 0; topRightRadius: index === 11 ? 8 : 0
                    bottomLeftRadius: index === 108 ? 8 : 0; bottomRightRadius: index === 119 ? 8 : 0
                    color: swatches.colorOf(index)
                }
            }
            Rectangle {
                visible: root.near(swatches.colorOf(swatches.at), root.opaque)
                x: Math.round(swatches.at % 12 * swatches.cell) - 2; y: Math.round(Math.floor(swatches.at / 12) * swatches.cellTall) - 2
                width: swatches.cell + 4; height: swatches.cellTall + 4
                radius: 5
                color: root.opaque
                border { width: 2.5; color: Theme.knob }
                SFocusRing { shown: swatches.byKeyboard && swatches.activeFocus; gap: -2 }
            }
            Rectangle { anchors.fill: parent; radius: 8; color: "transparent"; border { width: 1; color: Theme.controlBorder } }
            Connections { // Shows a color that came from outside, when the grid has it
                target: root
                function onSelectionChanged() {
                    if (root.near(swatches.colorOf(swatches.at), root.opaque)) return;
                    for (let i = 0; i < 120; i++) if (root.near(swatches.colorOf(i), root.opaque)) { swatches.at = i; return; }
                }
            }
            MouseArea {
                id: gridMouse
                cursorShape: Qt.PointingHandCursor
                function take(e: var): void {
                    const col = Math.max(0, Math.min(11, Math.floor(e.x / swatches.cell))), row = Math.max(0, Math.min(9, Math.floor(e.y / swatches.cellTall)));
                    swatches.choose(row * 12 + col);
                }
                anchors.fill: parent
                preventStealing: true
                onPressed: event => { swatches.forceActiveFocus(Qt.MouseFocusReason); swatches.byKeyboard = false; take(event); }
                onPositionChanged: event => take(event)
            }
        }
        Item {
            id: spectrum
            visible: root.mode === 1
            anchors.fill: parent
            Item {
                id: wheel
                readonly property real r: width / 2
                property bool byKeyboard: false
                width: parent.height - bright.height - 10; height: width
                anchors.horizontalCenter: parent.horizontalCenter
                activeFocusOnTab: true
                onActiveFocusChanged: byKeyboard = activeFocus && !wheelMouse.pressed
                Accessible.role: Accessible.ColorChooser
                Accessible.name: Theme.tr("Коло кольорів")
                Accessible.description: Theme.tr("Відтінок %1°, насиченість %2%").arg(Math.round(root.hue * 360)).arg(Math.round(root.saturation * 100))
                Accessible.focusable: true
                Keys.onPressed: event => { // Left, Right turn the hue, Up, Down go from and to the center
                    const far = event.modifiers & Qt.ShiftModifier ? 10 : 1;
                    const h = { [Qt.Key_Left]: -far, [Qt.Key_Right]: far }[event.key] ?? 0, s = { [Qt.Key_Up]: far, [Qt.Key_Down]: -far }[event.key] ?? 0;
                    if (!h && !s) return;
                    event.accepted = true;
                    byKeyboard = true;
                    root.hsb((root.hue + h / 360 + 1) % 1, Math.max(0, Math.min(1, root.saturation + s / 100)), root.brightness);
                }
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: -1
                        fillGradient: ConicalGradient {
                            centerX: wheel.r; centerY: wheel.r; angle: 0
                            GradientStop { position: 0; color: Qt.hsva(0, 1, 1, 1) }
                            GradientStop { position: 1 / 6; color: Qt.hsva(1 / 6, 1, 1, 1) }
                            GradientStop { position: 2 / 6; color: Qt.hsva(2 / 6, 1, 1, 1) }
                            GradientStop { position: 3 / 6; color: Qt.hsva(3 / 6, 1, 1, 1) }
                            GradientStop { position: 4 / 6; color: Qt.hsva(4 / 6, 1, 1, 1) }
                            GradientStop { position: 5 / 6; color: Qt.hsva(5 / 6, 1, 1, 1) }
                            GradientStop { position: 1; color: Qt.hsva(0, 1, 1, 1) }
                        }
                        PathAngleArc { centerX: wheel.r; centerY: wheel.r; radiusX: wheel.r; radiusY: wheel.r; startAngle: 0; sweepAngle: 360 }
                    }
                    ShapePath { // Saturation: white fades out to the edge
                        strokeWidth: -1
                        fillGradient: RadialGradient {
                            centerX: wheel.r; centerY: wheel.r; focalX: wheel.r; focalY: wheel.r; centerRadius: wheel.r
                            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 1) }
                            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0) }
                        }
                        PathAngleArc { centerX: wheel.r; centerY: wheel.r; radiusX: wheel.r; radiusY: wheel.r; startAngle: 0; sweepAngle: 360 }
                    }
                }
                Rectangle { anchors.fill: parent; radius: width / 2; color: Qt.rgba(0, 0, 0, 1 - root.brightness); border { width: 1; color: Theme.controlBorder } }
                Rectangle {
                    readonly property real turn: root.hue * 2 * Math.PI
                    x: wheel.r + Math.cos(turn) * root.saturation * (wheel.r - 1) - width / 2
                    y: wheel.r - Math.sin(turn) * root.saturation * (wheel.r - 1) - height / 2
                    width: 20; height: 20; radius: 10
                    color: root.opaque
                    border { width: 2.5; color: Theme.knob }
                    // Swells and runs after the finger
                    Behavior on x { enabled: !Theme.reduceMotion; SSpring { response: 0.18; dampingFraction: 0.75 } }
                    Behavior on y { enabled: !Theme.reduceMotion; SSpring { response: 0.18; dampingFraction: 0.75 } }
                    scale: wheelMouse.pressed && !Theme.reduceMotion ? 1.25 : 1
                    Behavior on scale { SSpring { response: 0.25; dampingFraction: 0.6; epsilon: 0.001 } }
                    Rectangle { anchors.fill: parent; anchors.margins: -1; radius: width / 2; color: "transparent"; border { width: 1; color: Theme.shadow } }
                    SFocusRing { shown: wheel.byKeyboard && wheel.activeFocus; gap: -1 }
                }
                MouseArea {
                    id: wheelMouse
                    cursorShape: Qt.PointingHandCursor
                    function take(e: var): void {
                        const x = e.x - wheel.r, y = wheel.r - e.y, far = Math.hypot(x, y);
                        root.hsb(far < 0.5 ? root.hue : (Math.atan2(y, x) / (2 * Math.PI) + 1) % 1, Math.min(1, far / (wheel.r - 1)), root.brightness);
                    }
                    anchors.fill: parent
                    preventStealing: true
                    onPressed: event => {
                        if (Math.hypot(event.x - wheel.r, event.y - wheel.r) > wheel.r + 4) return event.accepted = false;
                        wheel.forceActiveFocus(Qt.MouseFocusReason);
                        wheel.byKeyboard = false;
                        take(event);
                    }
                    onPositionChanged: event => take(event)
                }
            }
            SColorSlider {
                id: bright
                anchors.bottom: parent.bottom
                width: parent.width
                label: Theme.tr("Яскравість"); units: 100
                value: root.brightness
                colorAt: t => Qt.hsva(root.hue, root.saturation, t, 1)
                onMoved: v => root.hsb(root.hue, root.saturation, v)
            }
        }
        Column {
            visible: root.mode === 2
            width: parent.width
            spacing: 14
            SColorTabs { width: parent.width; controlSize: "small"; label: Theme.tr("Модель кольору"); options: ["RGB", "HSB", Theme.tr("Сірий")]; currentIndex: root.scale3; onPicked: i => root.scale3 = i }
            Column {
                visible: root.scale3 === 0
                spacing: 10
                SColorSlider { id: red; width: root.wide; label: Theme.tr("R, червоний"); value: root.selection.r; colorAt: t => Qt.rgba(t, root.selection.g, root.selection.b, 1); onMoved: v => root.rgb(v, root.selection.g, root.selection.b) }
                SColorSlider { width: root.wide; label: Theme.tr("G, зелений"); value: root.selection.g; colorAt: t => Qt.rgba(root.selection.r, t, root.selection.b, 1); onMoved: v => root.rgb(root.selection.r, v, root.selection.b) }
                SColorSlider { width: root.wide; label: Theme.tr("B, синій"); value: root.selection.b; colorAt: t => Qt.rgba(root.selection.r, root.selection.g, t, 1); onMoved: v => root.rgb(root.selection.r, root.selection.g, v) }
            }
            Column {
                visible: root.scale3 === 1
                spacing: 10
                SColorSlider { width: root.wide; label: Theme.tr("H, відтінок"); units: 360; value: root.hue; colorAt: t => Qt.hsva(t % 1, 1, 1, 1); onMoved: v => root.hsb(v, root.saturation, root.brightness) }
                SColorSlider { width: root.wide; label: Theme.tr("S, насиченість"); units: 100; value: root.saturation; colorAt: t => Qt.hsva(root.hue % 1, t, root.brightness, 1); onMoved: v => root.hsb(root.hue, v, root.brightness) }
                SColorSlider { width: root.wide; label: Theme.tr("B, яскравість"); units: 100; value: root.brightness; colorAt: t => Qt.hsva(root.hue % 1, root.saturation, t, 1); onMoved: v => root.hsb(root.hue, root.saturation, v) }
            }
            SColorSlider {
                visible: root.scale3 === 2
                width: root.wide; label: Theme.tr("K, рівень сірого"); units: 100
                value: Theme.luminance(root.opaque) <= 0 ? 0 : 0.299 * root.selection.r + 0.587 * root.selection.g + 0.114 * root.selection.b
                onMoved: v => root.rgb(v, v, v)
            }
        }
    }
    SColorSlider {
        visible: root.supportsOpacity
        width: root.wide
        label: Theme.tr("α, непрозорість"); units: 100; transparent: true
        value: root.alpha
        colorAt: t => Qt.alpha(root.opaque, t)
        onMoved: v => { root.alpha = v; root.picked(Qt.alpha(root.selection, v)); }
    }
    Row {
        spacing: 8
        Item {
            width: 40; height: field.height
            SColorChecker { anchors.fill: parent; radius: Theme.radius.small; visible: root.selection.a < 1 }
            Rectangle { anchors.fill: parent; radius: Theme.radius.small; color: root.selection; border { width: 1; color: Theme.controlBorder } }
        }
        SAccessField {
            id: field
            width: root.wide - 40 - dropper.width - 16
            mono: true
            label: Theme.tr("Колір у hex")
            placeholder: "#RRGGBB"
            invalid: root.parse(text) === null
            Component.onCompleted: text = root.hex // Not a binding: it would rewrite what is being typed
            onEdited: t => { const c = root.parse(t); if (c && t.replace("#", "").length > 3) root.picked(c); }
            onSubmitted: { const c = root.parse(text); if (c) root.picked(c); text = root.hex; } // #RGB counts only here: it can be the start of #RRGGBB
            Connections { target: root; function onHexChanged() { const c = root.parse(field.text); if (!field.input.activeFocus || !c || !root.near(c, root.selection)) field.text = root.hex; } }
            Connections { target: field.input; function onActiveFocusChanged() { if (!field.input.activeFocus) field.text = root.hex; } }
        }
        SButton {
            id: dropper
            icon: "colorize"
            label: enabled ? Theme.tr("Піпетка, лише в цьому вікні") : Theme.tr("Піпетка недоступна: немає зображення вікна")
            enabled: Theme.backdrop !== null
            onTriggered: root.eyedropperRequested()
        }
    }
    Flow {
        width: root.wide
        spacing: 7
        Repeater {
            model: root.savedColors
            SControl {
                id: saved
                required property var modelData
                required property int index
                width: 24; height: 24
                label: Theme.tr("Збережений колір ") + root.hexOf(modelData)
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                function forget(): void { root.savedColorsEdited(root.savedColors.filter((c, i) => i !== index)); }
                onClicked: root.picked(root.supportsOpacity ? modelData : Qt.alpha(modelData, 1))
                onRightClicked: forget()
                Keys.onDeletePressed: forget()
                SColorChecker { z: -2; anchors.fill: parent; radius: 12; visible: saved.modelData.a < 1 }
                plate: bead
                Rectangle {
                    id: bead
                    anchors.fill: parent; radius: 12
                    color: Theme.mix(saved.modelData, Theme.dark ? "#ffffff" : "#000000", saved.down ? 0.25 : saved.hovered ? 0.1 : 0)
                    border { width: 1; color: Theme.controlBorder }
                    SFocusRing { shown: saved.focusVisible }
                    Rectangle { visible: root.near(saved.modelData, root.selection); anchors.fill: parent; anchors.margins: 2; radius: 10; color: "transparent"; border { width: 2; color: Theme.knob } }
                }
            }
        }
        SButton { width: 24; height: 24; controlSize: "small"; borderShape: "circle"; icon: "add"; intent: "create"; label: Theme.tr("Зберегти колір"); onTriggered: root.save() }
    }
}
