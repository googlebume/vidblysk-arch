import qs.modules.common
import qs.modules.common.widgets
import qs.kit
import QtQuick

/** One value of the hardware: a symbol, a name and a level. `upright` is a narrow plate with the number above and the symbol below. */
Item {
    id: root
    required property real value
    required property string icon
    required property string name
    property bool upright: false
    property bool off: false // Muted: the level is kept but not heard
    property bool rotateIcon: false
    property bool scaleIcon: false
    property alias from: level.from
    property alias to: level.to
    readonly property alias held: level.editing
    signal moved(real value)
    property PanelFlow flow: null // Of the window, it outlives a change of the indicator
    readonly property bool flows: flow?.on ?? false
    readonly property bool coming: { // A step would not be seen yet
        if (!flows || !flow.shown) return false;
        const a = flow.body, b = flow.target;
        return flow.contentOpacity < 1 || Math.abs(a.x - b.x) + Math.abs(a.y - b.y) + Math.abs(a.width - b.width) + Math.abs(a.height - b.height) > 2;
    }
    onComingChanged: show()

    /** The window opens after the change. The knob starts from the value before it, so the first step is seen too */
    function begin(before: real): void {
        level.value = before;
        arrival.start();
    }
    function show(): void {
        if (arrival.running || coming || level.editing || level.value === value) return;
        level.steered = true;
        rest.restart();
        level.value = value;
    }
    onValueChanged: show()
    Timer { id: arrival; interval: 50; onTriggered: root.show() } // Until the window is there, a knob in it stands still
    Timer { id: rest; interval: 350; onTriggered: level.steered = false } // Longer than the pause before a held key repeats

    readonly property real margin: Appearance.sizes.elevationMargin
    readonly property real grown: Math.max(1, Theme.textScale)
    implicitWidth: (upright ? Math.max(56, number.implicitWidth + 20) : Math.round(260 * grown)) + 2 * margin
    implicitHeight: (upright ? Math.round(number.implicitHeight) + 208 : Math.round(title.implicitHeight) + 38) + 2 * margin
    Accessible.role: Accessible.Indicator
    Accessible.name: `${name} ${number.text}`

    StyledRectangularShadow { target: plate; visible: !root.flows }
    Rectangle {
        id: plate
        // An open lens hangs over the window and does not move with the plate. Here and not on the slider, which would look disabled
        enabled: !root.flows || (root.flow.shown && !root.coming)
        onEnabledChanged: if (!enabled) { level.thumbVisible = false; level.thumbVisible = true; } // Puts the lens back at once
        anchors.fill: parent
        anchors.margins: root.margin
        radius: root.upright ? width / 2 : Theme.radius.window
        color: root.flows ? "transparent" : Appearance.glass.osd.color
        opacity: root.flow?.contentOpacity ?? 1
        transform: root.flow?.contentTransform ?? []
        border.width: root.flows ? 0 : 1
        border.color: Theme.increaseContrast ? Theme.label2 : Appearance.colors.colLayer0Border
        GlassRim {}

        SSymbolEffect {
            id: symbol
            x: root.upright ? (parent.width - width) / 2 : 14
            y: root.upright ? parent.height - height - 16 : (parent.height - height) / 2
            width: 24
            height: 24
            name: root.icon
            filled: true
            size: 22 // The size of the font never moves: every one takes memory
            rotation: root.rotateIcon ? 180 * Math.min(1, root.value) : 0
            scale: root.scaleIcon ? 0.8 + 0.2 * Math.min(1, root.value) : 1
            Behavior on rotation { SSpring { response: 0.4 } }
            Behavior on scale { SSpring { response: 0.4; epsilon: 0.001 } }
        }
        SText {
            id: title
            visible: !root.upright
            anchors { left: symbol.right; leftMargin: 12; right: number.left; rightMargin: 8 }
            y: 8
            text: root.name
            emphasized: true
            elide: Text.ElideRight
        }
        SText {
            id: number
            x: root.upright ? (parent.width - width) / 2 : parent.width - width - 18
            y: root.upright ? 16 : 8
            level: root.upright ? "primary" : "secondary"
            emphasized: root.upright
            font.features: ({ tnum: 1 })
            text: Math.round((level.editing ? level.value : root.value) * 100)
        }
        SSlider {
            id: level
            vertical: root.upright
            x: root.upright ? (parent.width - width) / 2 : symbol.x + symbol.width + 10
            y: root.upright ? number.y + number.height + 8 : parent.height - height - 6
            width: root.upright ? 28 : parent.width - x - 16
            height: root.upright ? symbol.y - y - 8 : 20
            controlSize: "small"
            labelsHidden: true
            focusOnPress: false
            text: root.name
            tint: root.off ? Theme.label2 : Theme.accent
            surface: Theme.mix(Appearance.m3colors.m3surfaceContainer, Theme.label, Theme.fill.a)
            Accessible.ignored: true // The indicator says it
            onEdited: at => root.moved(at)
        }
    }
}
